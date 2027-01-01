#!/usr/bin/env bash
# Builds the Education site and checks it. Used by the deploy and the sync workflows,
# so nothing reaches main or the live site without passing the same checks.
set -euo pipefail

python3 -m venv venv
venv/bin/pip install -q -r requirements.txt
make generate-makefiles
make build-registered-projects
JEKYLL_ENV=production bundle exec jekyll build

for page in index.html profile.html login.html navigation/courses/index.html grades/index.html \
  help-desk/index.html topics/index.html ui-builder/index.html gamebuilder/v2/index.html \
  flask.html flask/api.html flask/api/microblog.html \
  assets/js/course-entry.js assets/js/projects/profile/profile-page.js \
  assets/js/projects/messages/messages-page.js; do
  test -f "_site/$page" || { echo "::error::Missing from the built site: $page"; exit 1; }
done
# Calls comes from Pages, so its page is only expected once a sync has brought it in.
if grep -Eq '^systems/calls(:|$)' _projects/.makeprojects && ! test -f _site/calls/index.html; then
  echo "::error::Missing from the built site: calls/index.html"; exit 1
fi
grep -Fq 'href="/education/flask/api"' _site/flask.html || { echo "::error::Links don't use the /education base path"; exit 1; }
if grep -Eq '^(games/cs-pathway|systems/onboarding)(:|$)' _projects/.makeprojects; then
  echo "::error::A project that Education leaves out was selected"; exit 1
fi
ruby -ryaml -e '
  config = YAML.safe_load_file("_config.yml")
  wanted = { "spring" => true, "courses_enabled" => true, "messages_enabled" => true,
             "profile_enabled" => true, "school_verification_enabled" => false }
  wrong = wanted.reject { |key, value| config[key] == value }.keys
  abort "::error::Wrong Education settings: #{wrong.join(", ")}" unless wrong.empty?'
