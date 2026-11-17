def handler(event, context):
    for record in event["Records"]:
        body = record["body"]
        print(f"Processing order: {body}")
        if "crash" in body:
            raise Exception(f"Could not process {body}")
    return {"status": "ok"}
