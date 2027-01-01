import os
import boto3

sns = boto3.client("sns")
TOPIC_ARN = os.environ["SNS_TOPIC_ARN"]


def lambda_handler(event, context):
    findings = event.get("detail", {}).get("findings", [])
    notified = 0

    for finding in findings:
        sev = finding.get("Severity", {}).get("Label", "UNKNOWN")
        if sev not in ["CRITICAL", "HIGH"]:
            continue

        title = finding.get("Title", "No Title")
        types = ", ".join(finding.get("Types", []))
        resources = finding.get("Resources", [{}])
        resource_id = resources[0].get("Id", "N/A") if resources else "N/A"
        account = finding.get("AwsAccountId", "Unknown")
        created = finding.get("CreatedAt", "Unknown")

        msg = (
            f"🚨 {sev} Security Hub Finding\n\n"
            f"Title: {title}\n"
            f"Type: {types}\n"
            f"Resource: {resource_id}\n"
            f"Account: {account}\n"
            f"Time: {created}\n\n"
            f"Action: Review in Security Hub and remediate manually (Tier 1)."
        )

        sns.publish(
            TopicArn=TOPIC_ARN,
            Subject=f"[{sev}] {title[:80]}",
            Message=msg,
        )
        notified += 1

    return {"status": "notified", "count": notified}




