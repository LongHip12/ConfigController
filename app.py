from flask import Flask, request, jsonify, send_from_directory
import os, json, time, random, string

app = Flask(__name__, static_folder='.')

DATA_FILE = os.path.join(os.path.dirname(__file__), 'data.json')
CONFIG_FILE = os.path.join(os.path.dirname(__file__), 'config.json')

# In-memory heartbeat: { username: last_ping_timestamp }
_heartbeats = {}

# Heartbeat timeout in seconds — if no ping for this long, user is offline
HEARTBEAT_TIMEOUT = 5


def load_data():
    if not os.path.exists(DATA_FILE):
        return {}
    with open(DATA_FILE, 'r', encoding='utf-8') as f:
        return json.load(f)


def save_data(data):
    with open(DATA_FILE, 'w', encoding='utf-8') as f:
        json.dump(data, f, indent=2, ensure_ascii=False)


def generate_key():
    def seg():
        return ''.join(random.choices(string.ascii_uppercase + string.digits, k=4))
    return f"{seg()}-{seg()}-{seg()}-{seg()}"


def is_online(username):
    ts = _heartbeats.get(username)
    if ts is None:
        return False
    return (time.time() - ts) <= HEARTBEAT_TIMEOUT


# ── Serve frontend ──────────────────────────────────────────────
@app.route('/')
def index():
    return send_from_directory('.', 'index.html')


@app.route('/config')
def get_config():
    with open(CONFIG_FILE, 'r', encoding='utf-8') as f:
        return app.response_class(f.read(), mimetype='application/json')


# ── Heartbeat (called by Lua every 1s) ─────────────────────────
@app.route('/heartbeat', methods=['POST'])
def heartbeat():
    body = request.get_json(force=True, silent=True) or {}
    username = body.get('username', '').strip()
    key = body.get('key', '').strip()
    if not username or not key:
        return jsonify({'error': 'missing username or key'}), 400

    data = load_data()
    user = data.get(username)
    if not user or user.get('key') != key:
        return jsonify({'error': 'invalid credentials'}), 401

    _heartbeats[username] = time.time()
    return jsonify({'status': 'ok', 'online': True})


# ── Online users list (polled by web every 1s) ─────────────────
@app.route('/online')
def online_users():
    now = time.time()
    online = [u for u, ts in _heartbeats.items() if (now - ts) <= HEARTBEAT_TIMEOUT]
    return jsonify({'online': online})


# ── Register key (called by Lua on first run) ───────────────────
@app.route('/register', methods=['POST'])
def register():
    body = request.get_json(force=True, silent=True) or {}
    username = body.get('username', '').strip()
    hwid = body.get('hwid', '').strip()
    if not username:
        return jsonify({'error': 'missing username'}), 400

    data = load_data()
    if username not in data:
        data[username] = {
            'key': generate_key(),
            'hwid': hwid,
            'web_control': False,
            'settings': {},
            'created_at': time.time()
        }
        save_data(data)

    return jsonify({
        'username': username,
        'key': data[username]['key']
    })


# ── Login (web) ─────────────────────────────────────────────────
@app.route('/login', methods=['POST'])
def login():
    body = request.get_json(force=True, silent=True) or {}
    username = body.get('username', '').strip()
    key = body.get('key', '').strip()
    if not username or not key:
        return jsonify({'error': 'missing fields'}), 400

    data = load_data()
    user = data.get(username)
    if not user or user.get('key') != key:
        return jsonify({'error': 'invalid username or key'}), 401

    if not is_online(username):
        return jsonify({'error': 'script_offline'}), 403

    return jsonify({
        'success': True,
        'username': username,
        'key': user['key'],
        'web_control': user.get('web_control', False)
    })


# ── Settings ────────────────────────────────────────────────────
@app.route('/settings/<username>', methods=['GET'])
def get_settings(username):
    data = load_data()
    user = data.get(username)
    if not user:
        return jsonify({'error': 'not found'}), 404
    return jsonify({
        'username': username,
        'web_control': user.get('web_control', False),
        'settings': user.get('settings', {})
    })


@app.route('/settings/<username>', methods=['POST'])
def save_settings(username):
    body = request.get_json(force=True, silent=True) or {}
    data = load_data()
    user = data.get(username)
    if not user:
        return jsonify({'error': 'not found'}), 404
    user['settings'] = body.get('settings', {})
    save_data(data)
    return jsonify({'status': 'ok', 'settings': user['settings']})


# ── Values (Lua polls this every 1s to sync UI elements) ────────
@app.route('/values/<username>', methods=['GET'])
def get_values(username):
    key = request.args.get('key', '').strip()
    data = load_data()
    user = data.get(username)
    if not user:
        return jsonify({'error': 'not found'}), 404
    if user.get('key') != key:
        return jsonify({'error': 'unauthorized'}), 401
    return jsonify({
        'web_control': user.get('web_control', False),
        'values': user.get('settings', {})
    })


# ── Push values FROM Lua to server ──────────────────────────────
@app.route('/values/<username>', methods=['POST'])
def push_values(username):
    body = request.get_json(force=True, silent=True) or {}
    key  = body.get('key', '').strip()
    data = load_data()
    user = data.get(username)
    if not user:
        return jsonify({'error': 'not found'}), 404
    if user.get('key') != key:
        return jsonify({'error': 'unauthorized'}), 401
    incoming = body.get('values', {})
    # Merge: incoming values overwrite, existing keys not in incoming stay
    current = user.get('settings', {})
    current.update(incoming)
    user['settings'] = current
    user['last_push'] = time.time()
    save_data(data)
    return jsonify({'status': 'ok', 'values': user['settings']})


@app.route('/settings/<username>/toggle', methods=['POST'])
def toggle_web_control(username):
    data = load_data()
    user = data.get(username)
    if not user:
        return jsonify({'error': 'not found'}), 404
    user['web_control'] = not user.get('web_control', False)
    save_data(data)
    return jsonify({'web_control': user['web_control']})


if __name__ == '__main__':
    port = int(os.environ.get('PORT', 5000))
    app.run(host='0.0.0.0', port=port, debug=False)
