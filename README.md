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
    let order = permit.Grant.spend(move g)
    "refunded $order"
}

pub fn handle_refund(order: str) -> str needs { shop_auth.Authz } fails { permit.Denied } {
    refund(shop_auth.authorize<shop_auth.RefundOrder>(order)?)
}
```

- **No proof, no call.** `refund` can't be called without a `Grant` for that exact permission.
- **The order comes from the proof**, so code can't check one order and refund another.
- **A grant is used at most once.** Copying or reusing one doesn't compile, and neither does
  forgetting to use it. If a later step in the same call fails, an unused grant is dropped.
- **Handlers declare it.** `needs { shop_auth.Authz }` is part of the signature.

## How it works

A project has one auth package. It declares:

1. A **realm key**, a type with a private field. Only this package can make one.
2. A type for each **permission**, with an id and whether it needs a fresh touch of a security key.
3. An **`Authz` service** that handlers name in `needs`, and the rules behind it.

`Rules.load` and `Subject.vouch` ask for the realm key, so no other package can load rules or vouch
for a person. A service alone would not be enough: in Blood, any function can `provide` its own
layer for a service. Here a fake layer can't answer yes, because the answer is a sealed type too.

See [`examples/shop_auth`](examples/shop_auth/auth.blood) for a whole auth package, and
[`examples/wiki`](examples/wiki/wiki.blood) for reading and editing, a filtered list, an action that
needs two permissions, a touch, and a background job.

## Try it

It needs Blood 0.0.25.

```sh
blood check
blood test
blood run app.main
sh attacks/run.sh
```

`attacks/` holds ways to cheat from handler code. The script tries each one and fails if Blood's
answer changes, or if a package here mentions `ffi`. `00` is honest code that must compile. `17`, `19`
and `20` compile too, and this README says why.

## What it does not do

- **One touch can give two grants** (attack `17` compiles). Mark the touch as spent in your `Authz`
  layer's `judge`. One answer from `judge` gives at most one grant (attack `18`).
- **It does not protect against your auth package.** Review that package with care.
- **`needs { Authz }` does not say who is asking.** Any code that can get a `Subject` can ask as that
  person (attack `19` compiles). Never let a public function return a `Subject` without checking a
  secret, such as a session token. The `sign_in` functions in the examples are stand-ins that don't.
- **It does not hold against native code.** A package with `ffi` in its manifest can write to raw
  memory and turn a no into a yes, even with `caps: []`. Trust such a package, and any dependency you
  give `allow_ffi`, as much as your auth package.
- It has no sign-in, sessions, storage, audit log or expiry. Rules are a role, a permission and a
  resource.

## License

[Apache 2.0](LICENSE)
