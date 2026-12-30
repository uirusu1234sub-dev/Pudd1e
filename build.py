import sys, os, base64, json, time, urllib.request, zipfile, io
from concurrent.futures import ThreadPoolExecutor
sys.path.insert(0, '/home/hatch/workspace/custom-connectors/custom.github/bin')
from github_api import call
sys.path.insert(0, '/opt/muse/skills/custom-connector-setup/bin')
from dynamic_credentials import add_surrogate_to_request

o, n = 'uirusu1234sub-dev', 'Pudd1e'
root = '/home/hatch/workspace/poth0le'
msg = sys.argv[1] if len(sys.argv) > 1 else 'Pudd1e 2.11.1'

s, d = call('GET', f'/repos/{o}/{n}')
if s == 404:
    s, d = call('POST', '/user/repos', {'name': n, 'private': True, 'auto_init': True})
    print('create repo', s, flush=True)
s, ref = call('GET', f'/repos/{o}/{n}/git/ref/heads/main')
base = ref['object']['sha']
s, commit = call('GET', f'/repos/{o}/{n}/git/commits/{base}')
base_tree = commit['tree']['sha']

files = []
for dirpath, dirs, filenames in os.walk(root):
    dirs[:] = [x for x in dirs if x not in ('.git', 'build', '__pycache__')]
    for fn in filenames:
        if fn == 'build.py' or fn.startswith('make_'):
            continue
        p = os.path.join(dirpath, fn)
        files.append((p, os.path.relpath(p, root)))
print('files', len(files), flush=True)

def upload(item):
    p, rel = item
    s, blob = call('POST', f'/repos/{o}/{n}/git/blobs',
                   {'content': base64.b64encode(open(p, 'rb').read()).decode(), 'encoding': 'base64'})
    if s not in (200, 201):
        raise RuntimeError(f'blob fail {rel} {s} {blob}')
    return {'path': rel, 'mode': '100755' if os.access(p, os.X_OK) else '100644',
            'type': 'blob', 'sha': blob['sha']}

with ThreadPoolExecutor(max_workers=8) as ex:
    tree = list(ex.map(upload, files))

# Delete paths that no longer exist locally (e.g. renamed poth0le/ -> Pudd1e/)
s, existing = call('GET', f'/repos/{o}/{n}/git/trees/{base_tree}?recursive=1')
local = {rel for _, rel in files}
for entry in existing.get('tree', []):
    if entry['type'] == 'blob' and entry['path'] not in local:
        tree.append({'path': entry['path'], 'mode': '100644', 'type': 'blob', 'sha': None})
        print('delete', entry['path'], flush=True)
s, t = call('POST', f'/repos/{o}/{n}/git/trees', {'base_tree': base_tree, 'tree': tree})
s, c = call('POST', f'/repos/{o}/{n}/git/commits', {'message': msg, 'tree': t['sha'], 'parents': [base]})
s, u = call('PATCH', f'/repos/{o}/{n}/git/refs/heads/main', {'sha': c['sha']})
print('pushed', s, c['sha'][:8], flush=True)

time.sleep(5)
s, d = call('POST', f'/repos/{o}/{n}/actions/workflows/build.yml/dispatches', {'ref': 'main'})
print('dispatch', s, flush=True)
run = None
for i in range(120):
    time.sleep(20)
    s, d = call('GET', f'/repos/{o}/{n}/actions/runs?per_page=1')
    if not d.get('workflow_runs'):
        continue
    run = d['workflow_runs'][0]
    print(run['status'], run['conclusion'], flush=True)
    if run['status'] == 'completed':
        break
print('run', run['id'], run['conclusion'], run['html_url'])
if run['conclusion'] == 'success':
    s, d = call('GET', f"/repos/{o}/{n}/actions/runs/{run['id']}/artifacts")
    art = d['artifacts'][0]
    req = urllib.request.Request(f"https://api.github.com/repos/{o}/{n}/actions/artifacts/{art['id']}/zip")
    add_surrogate_to_request(req, 'custom.github', allowed_hosts=['api.github.com'])
    with urllib.request.urlopen(req, timeout=180) as resp:
        data = resp.read()
    z = zipfile.ZipFile(io.BytesIO(data))
    os.makedirs('/home/hatch/workspace/your_files', exist_ok=True)
    for name in z.namelist():
        if name.endswith('.ipa'):
            out = '/home/hatch/workspace/your_files/' + os.path.basename(name)
            open(out, 'wb').write(z.read(name))
            print(out, os.path.getsize(out))
else:
    s, d = call('GET', f"/repos/{o}/{n}/actions/runs/{run['id']}/jobs")
    for j in d['jobs']:
        print(j['name'], j['conclusion'])
        for st in j['steps']:
            print(' ', st['name'], st['conclusion'])
    # fetch logs of failed job
    for j in d['jobs']:
        if j['conclusion'] == 'failure':
            req = urllib.request.Request(f"https://api.github.com/repos/{o}/{n}/actions/jobs/{j['id']}/logs")
            add_surrogate_to_request(req, 'custom.github', allowed_hosts=['api.github.com'])
            try:
                with urllib.request.urlopen(req, timeout=120) as resp:
                    logs = resp.read().decode('utf-8', 'replace')
                tail = [l for l in logs.splitlines() if 'error:' in l.lower() or 'Error' in l]
                print('\n'.join(tail[-60:]))
            except Exception as e:
                print('log fetch failed', e)
