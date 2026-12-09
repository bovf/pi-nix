---
name: spec-kit
description: Use GitHub Spec Kit’s Specify CLI and project-scoped Pi prompts for spec-driven development.
disable-model-invocation: true
---

# Spec Kit for Pi

Use the installed `specify` command, not an installer. Ask which project and whether the user wants it initialized: initialization writes templates, scripts and `.pi/prompts/`. Do not modify a project just because this skill is installed. For a **new named directory** run `specify init NAME --integration pi` after approval. In an initialized project use its generated prompts and `specify --help`. Version 1.4.9 bundles the core templates; no agent login, remote extensions, GitHub workflow or MCP service is needed to scaffold. Do not select any of those implicitly.
