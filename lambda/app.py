# lambda/app.py
import os, json, uuid, datetime, logging
import boto3
from decimal import Decimal

log = logging.getLogger()
log.setLevel(logging.INFO)

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table(os.environ["TRIPS_TABLE"])
s3 = boto3.client("s3")
RAW_BUCKET = os.environ["RAW_BUCKET_NAME"]

def _ok(body):    return {"statusCode": 200, "body": json.dumps(body)}
def _bad(body):   return {"statusCode": 400, "body": json.dumps(body)}
def _fail(body):  return {"statusCode": 500, "body": json.dumps(body)}

def _json_body(event):
    try:
        return json.loads(event.get("body") or "{}")
    except Exception:
        return {}

def _iso(dt): return dt.strftime("%Y-%m-%dT%H:%M:%SZ")
def _date_part(ts_iso): return (ts_iso or _iso(datetime.datetime.utcnow()))[:10]
def _to_decimal(x): return None if x is None else Decimal(str(x))

def _write_raw_to_s3(payload):
    ts = payload.get("ts") or _iso(datetime.datetime.utcnow())
    key = f"raw/ingest_dt={_date_part(ts)}/car_id={payload.get('car_id','unknown')}/{uuid.uuid4()}.json"
    s3.put_object(Bucket=RAW_BUCKET, Key=key, Body=json.dumps(payload).encode("utf-8"))

def lambda_handler(event, context):
    try:
        method = event.get("requestContext", {}).get("http", {}).get("method")
        if method != "POST":
            return {"statusCode": 405, "body": json.dumps({"error": "Method Not Allowed"})}

        payload = _json_body(event)
        log.info({"msg": "incoming", "payload": payload})

        evt = payload.get("event")
        if evt not in ("trip_started", "trip_ended"):
            return _bad({"error": "event must be trip_started or trip_ended"})

        for k in ("car_id", "trip_id", "ts"):
            if k not in payload:
                return _bad({"error": f"missing field: {k}"})

        # Always store raw
        _write_raw_to_s3(payload)

        car_id, trip_id = payload["car_id"], payload["trip_id"]

        if evt == "trip_started":
            item = {
                "car_id": car_id,
                "trip_id": trip_id,
                "start_ts": payload["ts"],
                "status": "open",
            }
            if "odometer_mi" in payload:
                item["start_odo"] = _to_decimal(payload["odometer_mi"])
            table.put_item(Item=item)
            return _ok({"ok": True, "action": "started"})

        # trip_ended
        resp = table.get_item(Key={"car_id": car_id, "trip_id": trip_id})
        base = resp.get("Item")
        if not base:
            # idempotent upsert if start never arrived
            base = {"car_id": car_id, "trip_id": trip_id}

        start_odo = base.get("start_odo")
        end_odo = payload.get("odometer_mi")
        distance = payload.get("distance_mi")

        if distance is None and start_odo is not None and end_odo is not None:
            try:
                distance = float(end_odo) - float(start_odo)
            except Exception as e:
                log.warning({"msg": "distance_compute_failed", "err": str(e)})
                distance = None

        update = {
            "end_ts": payload["ts"],
            "status": "closed",
        }
        if distance is not None:          update["distance_mi"]   = _to_decimal(distance)
        if "avg_mpg" in payload:          update["avg_mpg"]       = _to_decimal(payload["avg_mpg"])
        if "fuel_used_gal" in payload:    update["fuel_used_gal"] = _to_decimal(payload["fuel_used_gal"])

        expr_names = {f"#k{i}": k for i, k in enumerate(update.keys())}
        expr_vals  = {f":v{i}": v for i, v in enumerate(update.values())}
        set_expr   = ", ".join(f"{k} = {v}" for k, v in zip(expr_names.keys(), expr_vals.keys()))

        table.update_item(
            Key={"car_id": car_id, "trip_id": trip_id},
            UpdateExpression=f"SET {set_expr}",
            ExpressionAttributeNames=expr_names,
            ExpressionAttributeValues=expr_vals,
            ReturnValues="UPDATED_NEW",
        )
        return _ok({"ok": True, "action": "ended"})
    except Exception as e:
        log.exception("handler_failed")
        # Dev-only: return error detail (remove in prod)
        return _fail({"error": "internal", "detail": str(e)})
