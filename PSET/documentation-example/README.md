# Documentation example

This directory demonstrates how to include comments that can be parsed by DDox, the documentation generator built into Dub for DLang.

- **Please remember to add the author/copyright information at the top of every file.** (See app.d for an example.)
- See source/*.d for examples of how to comment modules.
- To generate documentation, run from top level directory:
- 1. dub build (or for specific files, dmd -D -X -Xfdocs.json source/*.d but replace * with files)
- 2. dub run ddox -- generate-html docs.json docs/

- You can create a CSS file docs/styles/ddox.css to have it apply to all docs

https://code.dlang.org/packages/ddox
