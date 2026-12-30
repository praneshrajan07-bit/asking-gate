#!/bin/bash
# pushes with the token of the account that owns the remote; nothing is stored
u=$(git remote get-url origin | sed -E 's#.*github.com/([^/]+)/.*#\1#'); export GH_TOKEN="$(gh auth token --user "$u")"
git -c credential.helper= -c credential.helper='!f(){ echo username=x-access-token; echo "password=$GH_TOKEN"; }; f' push -q origin HEAD
