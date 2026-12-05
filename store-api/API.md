# Store order bridge

Sends the partner store's orders to that store's admin panel and takes
status changes back. Code: `index.js`.

Setup (same value in both Firebase projects):

    firebase functions:secrets:set STORE_BRIDGE_SECRET --project vaibhav-s-ecommerce-app
    firebase functions:secrets:set STORE_BRIDGE_SECRET --project your-store-panel-project

Deploy by name, so no other function is touched:

    firebase deploy --only functions:store-api --project vaibhav-s-ecommerce-app

`storeOrderApi` (POST, header `x-bridge-secret`):

- `{"action":"list"}` returns `{"orders":[...]}`
- `{"action":"status","orderId":"...","status":"confirmed"}` returns `{"order":{...}}`
- `{"action":"stock","barcode":"...","stock":12}` sets that product's quantity

Status order: placed, confirmed, preparing, ready_for_pickup, picked_up,
out_for_delivery, delivered. It can be cancelled any time before pickup.
