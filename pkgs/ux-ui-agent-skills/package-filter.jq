# QA dependencies are runtime tools here; Playwright comes from locked nixpkgs.
.dependencies = ((.dependencies // {}) + (.devDependencies | del(.playwright)))
| del(.devDependencies, .scripts, .bin)
