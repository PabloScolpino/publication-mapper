# Deployment

The app runs on a k3s cluster, in two environments. Each is a GitHub environment and a namespace of its own.

| Environment | Namespace | Deployed by |
|---|---|---|
| `staging` | `publicationmapper-staging` | every push to `master`, once CI is green |
| `production` | `publicationmapper-production` | a `v*` tag on a commit that staging has run |

Each namespace holds two Helm releases: `publicationmapper-db` (Postgres 17, one pod with a volume) and `publicationmapper` (a migration Job, then one web pod).

CI builds the production image on every push to `master` and pushes it to `ghcr.io/pabloscolpino/publication-mapper`, tagged with the commit and `latest`. Deploys only look it up. CI also builds the development image, without pushing it.

GitHub's own runners reach the cluster over WireGuard, one deploy at a time, with the shared action [`nbcasts/vpn-k8s-helm-deploy`](https://github.com/nbcasts/vpn-k8s-helm-deploy). The namespaces, the deploy account, the pull secret `ghcr-credentials` and the backups belong to the homelab repo, not to these charts.

## GitHub settings

Repository variable `DEPLOY_ENABLED`: `true` turns deploys on. Without it the workflow does nothing.

In each environment:

| Name | Type | Value |
|---|---|---|
| `WIREGUARD_ENDPOINT`, `WIREGUARD_ENDPOINT_PUBLIC_KEY`, `WIREGUARD_PRESHARED_KEY` | secrets | `Endpoint`, `PublicKey` and `PresharedKey` under `[Peer]` in the VPN client's config file. The same in both |
| `WIREGUARD_IPS`, `WIREGUARD_PRIVATE_KEY` | secrets | `Address` (no spaces) and `PrivateKey` under `[Interface]` there |
| `WIREGUARD_ALLOWED_IPS` | secret | the cluster API's address and `/32`, not the value in that file |
| `KUBECONFIG` | secret | from the homelab repo, with context `<environment>-context` |
| `POSTGRES_PASSWORD` | secret | set before the first deploy. Changing it later does not change it in the database |
| `SECRET_KEY_BASE` | secret | `openssl rand -hex 64`, different in each |
| `CLOUDINARY_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | secrets | from Heroku. Staging shares production's images, see below |
| `FACEBOOK_APP_ID`, `FACEBOOK_APP_SECRET` | secrets | from Heroku |
| `GOOGLE_API_KEY` | secret | from Heroku |
| `INGRESS_HOST` | variable | the public address. **The app is public as soon as this is set and deployed** |

The VPN values that are not secret are stored as secrets too, because this repository's logs are public.

Do not add these secrets to the repository itself, only to the environments.

**Staging and images:** with production's Cloudinary keys, replacing or deleting a tag icon on staging deletes the real image.
