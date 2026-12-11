# Dens

Ready-made results of [`prompt.md`](https://github.com/skkdevcraft/agentden/blob/main/prompt.md).
Each folder is a complete set of files the prompt asks for: a filled-in form
(`prompt.md`) next to the Dockerfile, compose file, scripts and README it
produced. Copy one, change the values in `.env`, and build.

Use a den when your stack matches one of them. Otherwise copy the template
[`prompt.md`](https://github.com/skkdevcraft/agentden/blob/main/prompt.md), fill
in Part A, and give it to an LLM: that is the intended path, and a den is just a
worked example of it.

## Available

| Den | Runtime | Dev services | Agents | Git | Notes |
|---|---|---|---|---|---|
| [`minimal`](https://github.com/skkdevcraft/agentden/tree/main/dens/minimal) | Python 3, Node 24 (for Pi) | none | Pi, Herdr | local only | Every default from the template, nothing else. The place to start. |
| [`dotnet-sqlserver`](https://github.com/skkdevcraft/agentden/tree/main/dens/dotnet-sqlserver) | .NET 10 LTS (SDK 10.0.405), Python 3, Node 24 (for Pi) | SQL Server 2025 | Pi, Herdr | local only | `dotnet-ef` installed, EF Core and `dotnet run` checked in the built image, SQL Server as the `mssql` sidecar. |

More are added by running the prompt for another set of choices. Naming follows
`<runtime>[-<tooling>][-<service>...]`, for example `dotnet-sqlserver`,
`python-fastapi-postgres`, `node-react-redis`. Lowercase, hyphens, no dots, no
version numbers: pin versions inside the files, not in the folder name.

## What each den contains

```
prompt.md                the filled form that produced the folder
README.md                what is in it, how to start it, what was verified
Dockerfile
.dockerignore
compose.yaml
.env.example
.gitignore
entrypoint.sh
shell.sh
admin-shell.sh
rootfs/usr/local/bin/    guards, shims and install-skills
```

A den's `.env.example` is committed; the real `.env` is not.

## Keeping them honest

Each den is a snapshot of the prompt at a point in time, and the tools move:
package names change, paths move, versions go stale. When `prompt.md` changes,
regenerate a den and diff it against the committed one, so the example does not
quietly become wrong. The "What was verified" section of each README records the
date and what was checked.
