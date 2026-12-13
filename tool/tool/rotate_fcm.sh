#!/bin/bash
# Rota la llave del service account de Firebase y la guarda en Supabase (azkar_fcm).
# usage: bash rotate_fcm.sh <temp-token>
set -uo pipefail
TOKEN="${1:?token required}"
SA="firebase-adminsdk-fbsvc@azkar-alsalah-3c602.iam.gserviceaccount.com"
PROJ="azkar-alsalah-3c602"
API="https://xusgsvqawxabvmqinlvo.supabase.co/rest/v1/rpc/azkar_set_fcm_key"
PUB="sb_publishable_H6IGFl4elqSCYAixzEUn_Q_cDfPbORV"

echo "== keys before =="
gcloud iam service-accounts keys list --iam-account="$SA" --managed-by=user --format="value(name.basename(),validAfterTime)" || true

gcloud iam service-accounts keys create /tmp/fcm_key.json --iam-account="$SA" --project="$PROJ" || { echo "KEY_CREATE_FAILED"; exit 1; }

python3 - "$TOKEN" "$API" "$PUB" <<'PY'
import json, sys, urllib.request
token, api, pub = sys.argv[1], sys.argv[2], sys.argv[3]
data = json.load(open('/tmp/fcm_key.json'))
body = json.dumps({'p_token': token, 'p_json': json.dumps(data)}).encode()
req = urllib.request.Request(api, data=body, headers={'Content-Type': 'application/json', 'apikey': pub, 'Authorization': 'Bearer ' + pub})
try:
    print('stored:', urllib.request.urlopen(req, timeout=30).read().decode()[:80])
except Exception as e:
    print('STORE_FAILED:', str(e)[:200])
PY
rm -f /tmp/fcm_key.json
echo "== keys after =="
gcloud iam service-accounts keys list --iam-account="$SA" --managed-by=user --format="value(name.basename(),validAfterTime)"
