# DevOps

## GitHub Actions

- Pin third-party actions to a full commit SHA, with the version in a comment.
- Set `permissions:` to the least the job needs.
- Never echo secrets or pass them on the command line.

## Docker

- Use multi-stage builds. Ship only the runtime artifacts.
- Pin base images to a version tag, never `latest`.
- Run as a non-root user.
- Copy dependency manifests before source to keep the layer cache.
