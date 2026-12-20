# Backend Development Guidelines

> Conventions for the standalone HSTC Dr.COM shell-script archive.

---

## Overview

The application lives in root-level shell scripts deployed to `/etc/drcom`.
There is no current LuCI application, UCI service, or IPK packaging pipeline in this repository.
Read [Directory Structure](./directory-structure.md) before modifying application or distribution paths.

---

## Guidelines Index

| Guide | Description | Status |
|-------|-------------|--------|
| [Directory Structure](./directory-structure.md) | Script archive scope, deployment, exclusions, and verification | Complete |
| [Database Guidelines](./database-guidelines.md) | ORM patterns, queries, migrations | To fill |
| [Error Handling](./error-handling.md) | Error types, handling strategies | To fill |
| [Quality Guidelines](./quality-guidelines.md) | Code standards, forbidden patterns | To fill |
| [Logging Guidelines](./logging-guidelines.md) | Structured logging, log levels | To fill |

---

## How to Fill These Guidelines

For each guideline file:

1. Document your project's **actual conventions** (not ideals)
2. Include **code examples** from your codebase
3. List **forbidden patterns** and why
4. Add **common mistakes** your team has made

The goal is to help AI assistants and new team members understand how YOUR project works.

---

**Language**: All documentation should be written in **English**.
