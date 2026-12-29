# Permissions in the shop

| Permission | What it allows | Proof | Roles |
|---|---|---|---|
| `shop.order.read` | See an order | signed in | manager, clerk, robot |
| `shop.order.cancel` | Cancel an order before it ships | fresh passkey | manager |
| `shop.order.refund` | Pay money back for an order | approval of the exact action | manager, clerk (only `o-1`) |
| `shop.close` | Close the shop and delete its data | approval by two people | manager |

| Role | Who it is for |
|---|---|
| manager | Runs the shop |
| clerk | Works at the counter |
| robot | Programs that call the API |
