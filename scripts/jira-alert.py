#!/usr/bin/env python3
"""One open ticket per alert; a repeat of the same alert is added to it as a comment.

  jira-alert.py --key token-expiry-NAME --summary "..." --file message.txt

Credentials come from the environment only: JIRA_OAUTH_CLIENT_ID and
JIRA_OAUTH_CLIENT_SECRET (a service account, client-credentials grant). With
neither set it prints a notice and exits 3, so the workflow can fall back to
something else. JIRA_BASE_URL and JIRA_PROJECT_KEY are required; JIRA_ISSUE_TYPE,
JIRA_ASSIGNEE (an email) and JIRA_EXTRA_FIELDS (JSON merged into the new
ticket's fields, for fields the project requires) are optional.
"""
import json, os, re, sys, urllib.error, urllib.parse, urllib.request

NO_CREDENTIALS = 3


def arg(name):
    return sys.argv[sys.argv.index(name) + 1]


def call(method, url, token=None, body=None, form=None):
    data, headers = None, {"Accept": "application/json"}
    if form is not None:
        data = urllib.parse.urlencode(form).encode()
        headers["Content-Type"] = "application/x-www-form-urlencoded"
    elif body is not None:
        data = json.dumps(body).encode()
        headers["Content-Type"] = "application/json"
    if token:
        headers["Authorization"] = "Bearer " + token
    request = urllib.request.Request(url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            raw = response.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        # The response body can name the field at fault; it never contains the credentials.
        sys.exit(f"{method} {url.split('?')[0]} answered {e.code}: {e.read()[:600].decode(errors='replace')}")


def adf(text):
    paragraphs = [p.strip() for p in text.split("\n\n") if p.strip()] or ["(empty)"]
    return {"type": "doc", "version": 1, "content": [
        {"type": "paragraph", "content": [{"type": "text", "text": p}]} for p in paragraphs]}


def main():
    key = re.sub(r"[^a-z0-9]+", "-", arg("--key").lower()).strip("-")
    summary, text = arg("--summary"), open(arg("--file")).read()
    client, secret = os.environ.get("JIRA_OAUTH_CLIENT_ID"), os.environ.get("JIRA_OAUTH_CLIENT_SECRET")
    if not client or not secret:
        print("Ticket credentials are not set (JIRA_OAUTH_CLIENT_ID / JIRA_OAUTH_CLIENT_SECRET): no ticket raised.")
        sys.exit(NO_CREDENTIALS)
    base, project = os.environ["JIRA_BASE_URL"].rstrip("/"), os.environ["JIRA_PROJECT_KEY"]

    token = call("POST", "https://auth.atlassian.com/oauth/token", form={
        "grant_type": "client_credentials", "client_id": client, "client_secret": secret,
        "audience": "api.atlassian.com"})["access_token"]
    sites = call("GET", "https://api.atlassian.com/oauth/token/accessible-resources", token)
    site = next((s for s in sites if s.get("url", "").rstrip("/") == base), sites[0] if sites else None)
    if not site:
        sys.exit("The service account can reach no site.")
    api = f"https://api.atlassian.com/ex/jira/{site['id']}/rest/api/3"

    jql = f'project = {project} AND labels = "ci-alert" AND labels = "{key}" AND statusCategory != Done ORDER BY created DESC'
    found = call("POST", f"{api}/search/jql", token, body={"jql": jql, "maxResults": 1, "fields": ["summary"]}).get("issues", [])
    if found:
        call("POST", f"{api}/issue/{found[0]['key']}/comment", token, body={"body": adf("Still open. " + text)})
        print(f"commented on {base}/browse/{found[0]['key']}")
        return

    fields = {"project": {"key": project}, "issuetype": {"name": os.environ.get("JIRA_ISSUE_TYPE") or "Task"},
              "summary": summary, "description": adf(text), "labels": ["ci-alert", key]}
    assignee = os.environ.get("JIRA_ASSIGNEE")
    users = call("GET", f"{api}/user/search?query={urllib.parse.quote(assignee)}", token) if assignee else []
    if users:
        fields["assignee"] = {"accountId": users[0]["accountId"]}
    fields.update(json.loads(os.environ.get("JIRA_EXTRA_FIELDS") or "{}"))
    made = call("POST", f"{api}/issue", token, body={"fields": fields})
    print(f"opened {base}/browse/{made['key']}")


if __name__ == "__main__":
    main()
