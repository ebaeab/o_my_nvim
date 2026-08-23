@echo off
node "%~dp0..\packages\pyright\node_modules\pyright\langserver.index.js" --stdio %*
