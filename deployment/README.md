# Deployment

The app runs on a k3s cluster, in two environments. Each is a GitHub environment and a namespace of its own.

| Environment | Namespace | Deployed by |
|---|---|---|
| `staging` | `publicationmapper-staging` | every push to `master`, once CI is green |
| `production` | `publicationmapper-production` | a `v*` tag on a commit that staging has run |

Each namespace holds two Helm releases: `publicationmapper-db` (Postgres 17, one pod with a volume) and `publicationmapper` (a migration Job, then one web pod).

GitHub's own runners reach the cluster over WireGuard, one deploy at a time. The namespaces, the deploy account, the pull secret `ghcr-credentials` and the backups belong to the homelab repo, not to these charts.

## GitHub settings

Repository variable `DEPLOY_ENABLED`: `true` turns deploys on. Without it the workflow does nothing.

In each environment:

| Name | Type | Value |
|---|---|---|
| `WIREGUARD_CONFIG` | secret | the VPN client's config file, whole. The same in both |
| `KUBECONFIG` | secret | from the homelab repo, with context `<environment>-context` |
| `POSTGRES_PASSWORD` | secret | set before the first deploy. Changing it later does not change it in the database |
| `SECRET_KEY_BASE` | secret | `openssl rand -hex 64`, different in each |
| `CLOUDINARY_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | secrets | from Heroku. Staging shares production's images, see below |
| `FACEBOOK_APP_ID`, `FACEBOOK_APP_SECRET` | secrets | from Heroku |
| `GOOGLE_API_KEY` | secret | from Heroku |
| `INGRESS_HOST` | variable | the public address. **The app is public as soon as this is set and deployed** |

Do not add these secrets to the repository itself, only to the environments.

**Staging and images:** with production's Cloudinary keys, replacing or deleting a tag icon on staging deletes the real image.
