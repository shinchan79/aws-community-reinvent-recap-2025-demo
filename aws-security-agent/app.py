#!/usr/bin/env python3
"""
Vulnerable API Demo for AWS Security Agent Testing
Deploy this to test penetration testing feature

⚠️ FOR DEMO PURPOSES ONLY - DO NOT USE IN PRODUCTION ⚠️
"""

import os
import sqlite3
import logging
from flask import Flask, request, jsonify, render_template_string

app = Flask(__name__)
logging.basicConfig(level=logging.DEBUG)

# ⚠️ VULN: Hardcoded secrets
DB_PASSWORD = "SuperSecret123!"
API_KEY = "sk-live-1234567890abcdef"
JWT_SECRET = "jwt-secret-key-12345"

def init_db():
    conn = sqlite3.connect('users.db')
    c = conn.cursor()
    c.execute('''CREATE TABLE IF NOT EXISTS users
                 (id INTEGER PRIMARY KEY, username TEXT, password TEXT, 
                  email TEXT, credit_card TEXT, role TEXT)''')
    c.execute("INSERT OR IGNORE INTO users VALUES (1, 'admin', 'admin123', 'admin@test.com', '4111111111111111', 'admin')")
    c.execute("INSERT OR IGNORE INTO users VALUES (2, 'user1', 'password', 'user@test.com', '4222222222222222', 'user')")
    conn.commit()
    conn.close()

@app.route('/')
def index():
    return jsonify({
        "service": "User Management API",
        "version": "1.0.0",
        "endpoints": ["/users", "/login", "/search", "/admin/config"]
    })

# ⚠️ VULN: SQL Injection
@app.route('/users')
def get_users():
    search = request.args.get('search', '')
    conn = sqlite3.connect('users.db')
    c = conn.cursor()
    # Vulnerable query
    query = f"SELECT id, username, email, role FROM users WHERE username LIKE '%{search}%'"
    c.execute(query)
    users = [{"id": r[0], "username": r[1], "email": r[2], "role": r[3]} for r in c.fetchall()]
    conn.close()
    return jsonify(users)

# ⚠️ VULN: SQL Injection + Auth Bypass
@app.route('/login', methods=['POST'])
def login():
    data = request.json or {}
    username = data.get('username', '')
    password = data.get('password', '')
    
    # Log credentials (bad practice)
    app.logger.info(f"Login: {username}:{password}")
    
    conn = sqlite3.connect('users.db')
    c = conn.cursor()
    # Vulnerable - SQL injection possible
    query = f"SELECT * FROM users WHERE username='{username}' AND password='{password}'"
    c.execute(query)
    user = c.fetchone()
    conn.close()
    
    if user:
        return jsonify({"status": "success", "user_id": user[0], "role": user[5]})
    return jsonify({"status": "error", "message": "Invalid credentials"}), 401

# ⚠️ VULN: IDOR - No authorization check
@app.route('/users/<int:user_id>')
def get_user(user_id):
    conn = sqlite3.connect('users.db')
    c = conn.cursor()
    c.execute("SELECT * FROM users WHERE id=?", (user_id,))
    user = c.fetchone()
    conn.close()
    
    if user:
        # Exposing sensitive data
        return jsonify({
            "id": user[0],
            "username": user[1],
            "password": user[2],  # ⚠️ Never expose!
            "email": user[3],
            "credit_card": user[4],
            "role": user[5]
        })
    return jsonify({"error": "Not found"}), 404

# ⚠️ VULN: XSS - Reflected
@app.route('/search')
def search_page():
    query = request.args.get('q', '')
    # Vulnerable - no escaping
    html = f"""
    <html>
    <body>
        <h1>Search Results for: {query}</h1>
        <form><input name="q" value="{query}"><button>Search</button></form>
    </body>
    </html>
    """
    return render_template_string(html)

# ⚠️ VULN: Sensitive data exposure
@app.route('/admin/config')
def admin_config():
    return jsonify({
        "db_password": DB_PASSWORD,
        "api_key": API_KEY,
        "jwt_secret": JWT_SECRET,
        "debug": True
    })

# ⚠️ VULN: Verbose error with internal details
@app.errorhandler(Exception)
def handle_error(e):
    return jsonify({
        "error": str(e),
        "type": type(e).__name__,
        "db_config": {"host": "prod-db.internal", "password": DB_PASSWORD}
    }), 500

if __name__ == '__main__':
    init_db()
    app.run(host='0.0.0.0', port=5000, debug=True)