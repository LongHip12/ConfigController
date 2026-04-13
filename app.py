from flask import Flask, request, jsonify, send_from_directory
import os, json, random, string, time

app = Flask(__name__, static_folder='.')

_stored_values = {}
_user_list = {}
_online_status = {}

def _load_user_list():
    global _user_list
    path = os.path.join(os.path.dirname(__file__), 'userlist.json')
    if os.path.exists(path):
        with open(path, 'r', encoding='utf-8') as f:
            _user_list = json.load(f)

def _save_user_list():
    path = os.path.join(os.path.dirname(__file__), 'userlist.json')
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(_user_list, f, indent=2)

def _generate_key():
    chars = string.ascii_lowercase + string.digits
    segments = [''.join(random.choices(chars, k=4)) for _ in range(5)]
    return '-'.join(segments)

_load_user_list()

@app.route('/')
def index():
    return send_from_directory('.', 'index.html')

@app.route('/config')
def get_config():
    config_path = os.path.join(os.path.dirname(__file__), 'config.json')
    with open(config_path, 'r', encoding='utf-8') as f:
        return app.response_class(f.read(), mimetype='application/json')

@app.route('/lonelyhub/api/v1', methods=['GET', 'POST'])
def api_v1():
    global _stored_values
    t = request.args.get('type', '')

    if t == '64584e6c636d7870633351':
        if request.method == 'GET':
            return jsonify(_user_list)

        if request.method == 'POST':
            data = request.get_json(force=True, silent=True) or {}
            user_id = data.get('userId', '').strip()
            if not user_id:
                return jsonify({'error': 'missing userId'}), 400

            if user_id not in _user_list:
                key = _generate_key()
                _user_list[user_id] = {'key': key, 'createdAt': int(time.time())}
                _save_user_list()
                return jsonify({'status': 'created', 'userId': user_id, 'key': key})

            return jsonify({'status': 'exists', 'userId': user_id, 'key': _user_list[user_id]['key']})

    if t == '646d4673645755':
        if request.method == 'GET':
            auth_user = request.args.get('userId', '').strip()
            auth_key = request.args.get('key', '').strip()
            if auth_user and auth_key:
                if auth_user not in _user_list or _user_list[auth_user].get('key') != auth_key:
                    return jsonify({'error': 'unauthorized'}), 401
            return jsonify(_stored_values)

        if request.method == 'POST':
            data = request.get_json(force=True, silent=True) or {}
            user_id = data.get('_userId', '').strip()
            user_key = data.get('_userKey', '').strip()

            if user_id and user_key:
                if user_id not in _user_list or _user_list[user_id].get('key') != user_key:
                    return jsonify({'error': 'unauthorized'}), 401

            payload = {k: v for k, v in data.items() if not k.startswith('_')}
            _stored_values = payload
            return jsonify({'status': 'ok', 'saved': _stored_values})

    if t == 'online':
        if request.method == 'POST':
            data = request.get_json(force=True, silent=True) or {}
            user_id = data.get('userId', '').strip()
            user_key = data.get('key', '').strip()
            online = data.get('online', False)

            if not user_id or user_id not in _user_list or _user_list[user_id].get('key') != user_key:
                return jsonify({'error': 'unauthorized'}), 401

            _online_status[user_id] = {'online': online, 'ts': int(time.time())}
            return jsonify({'status': 'ok', 'online': online})

        if request.method == 'GET':
            return jsonify(_online_status)

    return jsonify({'error': 'unknown type'}), 400

@app.route('/lonelyhub/api/v1/auth', methods=['POST'])
def auth():
    data = request.get_json(force=True, silent=True) or {}
    user_id = data.get('userId', '').strip()
    user_key = data.get('key', '').strip()
    if not user_id or not user_key:
        return jsonify({'error': 'missing fields'}), 400
    if user_id not in _user_list or _user_list[user_id].get('key') != user_key:
        return jsonify({'error': 'invalid credentials'}), 401
    return jsonify({'status': 'ok', 'userId': user_id})

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 5000))
    app.run(host='0.0.0.0', port=port, debug=False)
