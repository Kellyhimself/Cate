 keytool -list -v -alias kelly -keystore release.jks

 ```test for mpesa return message in docker:```
docker compose exec api bash -lc @'
python - <<'PY'
import os
import json
import base64
from datetime import datetime
from urllib import request, error

consumer_key = os.environ['MPESA_CONSUMER_KEY']
consumer_secret = os.environ['MPESA_CONSUMER_SECRET']
short_code = os.environ['MPESA_SHORT_CODE']
passkey = os.environ['MPESA_PASSKEY']
callback = os.environ['MPESA_CALLBACK_URL']
phone = '254708374149'
amount = 2500
account = '1'

basic = base64.b64encode('{}:{}'.format(consumer_key, consumer_secret).encode()).decode()
token_req = request.Request(
    'https://sandbox.safaricom.co.ke/oauth/v1/generate?grant_type=client_credentials',
    headers={'Authorization': 'Basic {}'.format(basic)}
)
with request.urlopen(token_req) as resp:
    token_data = json.loads(resp.read().decode())

token = token_data.get('access_token')
print('Access token:', token)

timestamp = datetime.utcnow().strftime('%Y%m%d%H%M%S')
password = base64.b64encode((short_code + passkey + timestamp).encode()).decode()

payload = {
    'BusinessShortCode': short_code,
    'Password': password,
    'Timestamp': timestamp,
    'TransactionType': 'CustomerPayBillOnline',
    'Amount': amount,
    'PartyA': phone,
    'PartyB': short_code,
    'PhoneNumber': phone,
    'CallBackURL': callback,
    'AccountReference': account,
    'TransactionDesc': 'Tr Cate ECD Subscription'
}
print('Payload:', json.dumps(payload, indent=2))

stk_req = request.Request(
    'https://sandbox.safaricom.co.ke/mpesa/stkpush/v1/processrequest',
    data=json.dumps(payload).encode(),
    headers={
        'Authorization': 'Bearer {}'.format(token),
        'Content-Type': 'application/json'
    }
)
try:
    with request.urlopen(stk_req) as resp:
        body = resp.read().decode()
        print('Response:', body)
except error.HTTPError as exc:
    print('HTTP error:', exc.code)
    print(exc.read().decode())
PY
'@