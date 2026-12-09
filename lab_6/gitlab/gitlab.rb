# Настройки GitLab (omnibus). Подключается через GITLAB_OMNIBUS_CONFIG в docker-compose.yml.

external_url 'https://gitlab.lab6.test:8443'

# TLS заканчивается на внешнем nginx, внутри сети GitLab слушает обычный HTTP
nginx['listen_port'] = 80
nginx['listen_https'] = false
nginx['proxy_set_headers'] = { 'X-Forwarded-Proto' => 'https', 'X-Forwarded-Ssl' => 'on' }
# настоящий IP клиента берём из заголовка нашего nginx
nginx['real_ip_trusted_addresses'] = ['172.30.6.10/32']
nginx['real_ip_header'] = 'X-Forwarded-For'
gitlab_rails['trusted_proxies'] = ['172.30.6.10/32']
letsencrypt['enable'] = false

# встроенный container registry, наружу тоже только через внешний nginx
registry_external_url 'https://registry.lab6.test:8443'
registry_nginx['listen_port'] = 5050
registry_nginx['listen_https'] = false
registry_nginx['proxy_set_headers'] = { 'X-Forwarded-Proto' => 'https', 'X-Forwarded-Ssl' => 'on' }

# ---------- единый вход через Keycloak (OmniAuth OpenID Connect) ----------
gitlab_rails['omniauth_enabled'] = true
gitlab_rails['omniauth_allow_single_sign_on'] = ['openid_connect']
gitlab_rails['omniauth_block_auto_created_users'] = false   # пользователь из Keycloak сразу активен
gitlab_rails['omniauth_providers'] = [
  {
    name: 'openid_connect',
    label: 'Keycloak',
    args: {
      name: 'openid_connect',
      scope: ['openid', 'profile', 'email'],
      response_type: 'code',
      issuer: 'https://keycloak.lab6.test:8443/realms/company',
      discovery: true,
      client_auth_method: 'basic',
      uid_field: 'preferred_username',
      pkce: true,
      client_options: {
        identifier: 'gitlab',
        secret: ENV['GITLAB_CLIENT_SECRET'],
        redirect_uri: 'https://gitlab.lab6.test:8443/users/auth/openid_connect/callback'
      }
    }
  }
]

# ---------- экономим память: это ноутбук, а не сервер ----------
puma['worker_processes'] = 0
sidekiq['concurrency'] = 8
prometheus_monitoring['enable'] = false
gitlab_kas['enable'] = false
postgresql['shared_buffers'] = '256MB'
