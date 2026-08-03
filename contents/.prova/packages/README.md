# Project packages

Each top-level directory here is a project-local package. They're discovered because the manifest
declares this directory as the packages directory (`packages = ".prova/packages"` in `.prova/prova.toml`) — a
proof then reaches one with `require("<dir-name>")`, no per-package entry needed.

This scaffold ships one: [`lib/`](lib/), your project's shared library. Add more as your suites grow
(e.g. a `fixtures/` package, or a wrapper around a service you drive). To pull in a *published* package
instead, declare it under `[dependencies]` in the manifest (a local path or a pinned git source).
