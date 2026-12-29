# blood-permit

Permissions as types for [Blood](https://github.com/anomalyco/blood). A sensitive function asks for
proof that a permission was granted, and only your auth package can make that proof.

> [!WARNING]
> **This is an experiment. Do not protect anything real with it.** Blood is early pre-alpha, and its
> ownership checker, which this library relies on, has known gaps. Nobody independent has reviewed
> this code.

## The idea

```rust
pub fn refund(move g: permit.Grant<shop_auth.Shop, shop_auth.RefundOrder>) -> str {
    let action = permit.Grant.spend(move g)
    "refunded ${action.cents} on ${action.order}"
}

pub fn handle_refund(order: str, cents: u64) -> str needs { shop_auth.Authz } fails { permit.Denied } {
    refund(shop_auth.authorize(shop_auth.RefundOrder { order: order.clone(), cents })?)
}
```

- **No proof, no call.** `refund` can't be called without a `Grant` for that exact permission.
- **The action comes out of the proof**, so code can't check one amount and refund another.
- **A grant is used at most once.** Copying or reusing one doesn't compile, and neither does
  forgetting to use it. If a later step in the same call fails, an unused grant is dropped.
- **Handlers declare it.** `needs { shop_auth.Authz }` is part of the signature.

## The catalog

Every permission is a type, and it says what it is for and how much proof it asks for:

```rust
@derive(std.Json)
pub struct RefundOrder { pub order: str, pub cents: u64 }
impl permit.Permission for RefundOrder {
    fn id() -> str { "shop.order.refund" }
    fn about() -> str { "Pay money back for an order" }
    fn need() -> permit.Need { .Approval }
    fn resource(action: RefundOrder) -> str { action.order.clone() }
}
```

Roles name those types, so a misspelled permission doesn't compile:

```rust
permit.Role { name: "clerk", about: "Works at the counter", may: [
    permit.allow<ReadOrder>("*"), permit.allow<RefundOrder>("o-1"),
] }
```

`Rules.load` refuses a catalog that lists something twice, has a permission nobody may use, or has a
role with a permission that isn't listed. `Rules.inventory` prints the catalog as a table, like
[this one](examples/shop_auth/CATALOG.md). CI fails when that page is out of date, so a change to who
may do what always shows up in review.

## Four patterns

| Pattern | What it gives you | Where |
|---|---|---|
| Step-up sign-in | `need()` returns `.Passkey`, and a session alone is not enough. The proof lasts five minutes. | [permit.blood](lib/permit.blood) |
| Approval of one exact action | With `.Approval` the person signs the order and the amount. The signature is useless for anything else, and works once. `.TwoPeople` also asks for a second person, who signs for this person's request. | [approval.blood](lib/approval.blood) |
| Signed requests | The client signs each request and the server keeps only a public key, so a leaked database or log opens nothing. The signed text follows [RFC 9421](https://www.rfc-editor.org/rfc/rfc9421). | [request.blood](lib/request.blood) |
| Tokens that only get weaker | Whoever holds a token can add a limit and pass it on, without asking the server. Nobody can take a limit off. | [token.blood](lib/token.blood) |

[`examples/shop_check`](examples/shop_check/check.blood) shows each of them working and being attacked.

## How it works

A project has one auth package. It declares:

1. A **realm key**, a type with a private field. Only this package can make one.
2. The **catalog**.
3. An **`Authz` service** that handlers name in `needs`, and the layer that answers it.

`Rules.load`, `Rules.judge`, `Subject.vouch` and `Approval.verify` ask for the realm key, so no other
package can load a catalog, answer a question, or vouch for a person or an approval. A service alone
would not be enough: in Blood, any function can `provide` its own layer for a service. Here a fake
layer can't answer yes, because the answer is a sealed type too.

**Give handler packages `caps: []`.** The real `Authz` layer reads the clock, and a package without the
`Clock` capability can't build a layer that does. So a handler can't start its own `Authz` as somebody
else (attack `19`), feed it a stopped clock (attack `26`), or make a token for somebody else (attack `32`).
Anything in your auth package that hands out rights belongs behind a layer like that.

See [`examples/shop_auth`](examples/shop_auth) for a whole auth package, and
[`examples/wiki`](examples/wiki/wiki.blood) for reading and editing, a filtered list, an action that
needs two permissions, and a background job.

## Try it

It needs Blood 0.0.25.

```sh
blood check
blood test
blood run app.main
blood run app.catalog.main
sh attacks/run.sh
```

`attacks/` holds ways to cheat from handler code. The script tries each one and fails if Blood's
answer changes, or if a package here mentions `ffi`. `00` is honest code that must compile. `17` and
`20` compile too, and this README says why.

## What it does not do

- **The passkeys in the examples are stand-ins.** They are plain Ed25519 signatures. A real project
  has to check WebAuthn, with the hash of the `Statement` as the challenge. A passkey prompt also
  doesn't show what is being approved, so the page that asks still has to be honest.
- **It does not remember nonces.** `Approval.verify` and `request.verify` check a signature, and your
  auth package must refuse a nonce it has seen. The example keeps them in memory. Use a database
  table with a unique column, or a restart or a second server lets an old signature in again.
- **It does not read HTTP headers.** `request.blood` builds and checks the signed text only.
- **A token is still a secret.** Whoever steals one can use it until it runs out, so keep `until`
  close. Tokens and signed requests are separate here, and nothing ties a token to a key.
- **One fresh passkey can give many grants** for five minutes (attack `17` compiles). Use `.Approval`
  where that is too much.
- **It does not protect against your auth package**, or against a package that has the capabilities
  of its `Authz` layer and can get hold of a `Subject`. Review those with care.
- **It does not hold against native code.** A package with `ffi` in its manifest can write to raw
  memory and turn a no into a yes, even with `caps: []`. Trust such a package, and any dependency you
  give `allow_ffi`, as much as your auth package.
- It has no accounts, sessions, storage or audit log.

## License

[Apache 2.0](LICENSE)
