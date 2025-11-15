# Documentation example

This directory demonstrates how to include comments that can be parsed by DDox, the documentation generator built into Dub for DLang.

- Please see source/*.d for examples of how to comment modules.
- To generate documentation, run from top level directory:
- 1. dmd -D -X -Xfdocs.json source/*.d
- 2. dub run ddox -- generate-html docs.json docs/

- You can create a CSS file docs/styles/ddox.css to have it apply to all docs

https://code.dlang.org/packages/ddox
