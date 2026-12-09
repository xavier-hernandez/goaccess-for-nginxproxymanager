#!/bin/bash
# SITES mode: one goaccess process per site behind nginx on :7880, each report
# at /?host=<name>. Runs instead of the LOG_TYPE setup when SITES is set.
#   Built in, from live logs only (no *.gz):
#     all          "/", every proxy host
#     redirection  redirection and dead hosts (once NPM writes their logs)
#     default      requests by IP or unknown host: fallback logs (same)
#   /opt/proxy_host     NPM's /data/nginx/proxy_host, mounted read-only: every
#                       proxy host becomes a site named after its first domain
#   SITES               "name=ids ..." groups or renames proxy hosts, e.g. "blog=11
#                       shop=21,22"; a proxy host used here gets no site of its own.
#                       name: A-Z a-z 0-9 . _ ~ : @ / * -
#   EXCLUDE_HOSTS       names or proxy host ids that get no site
#   SKIP_ARCHIVED_LOGS  True skips *.gz for the proxy host sites too
#   EXCLUDE_IPS         IPs/ranges separated by commas, spaces or new lines
#   Lists are separated by spaces or new lines.
#   BASIC_AUTH, HTML_REFRESH, KEEP_LAST, PROCESSING_THREADS, PERSIST, RESTORE,
#   DB_PATH (one sub-directory per site) and DEBUG work as without SITES.
# The site list is at /sites/, and every report's title becomes a site menu.
source "$(dirname "$0")/funcs/internal.sh"
source "$(dirname "$0")/funcs/environment.sh"
set -f  # SITES and EXCLUDE_IPS are split on spaces, never expanded as globs

goan_log_path=/opt/log
goaccess_debug_file=/goaccess-logs/goaccess.debug
goaccess_invalid_file=/goaccess-logs/goaccess.invalid
conf_dir=/goaccess-config/sites
archives=/goaccess-logs/archives
html=/var/www/html
fmt_npm='[%d:%t %^] %^ %^ %s - %m %^ %v "%U" [Client %h] [Length %b] [Gzip %^] [Sent-to %^] "%u" "%R"'
fmt_redirection='[%d:%t %^] %s - %m %^ %v "%U" [Client %h] [Length %b] [Gzip %^] "%u" "%R"'
mkdir -p "$conf_dir" "$archives" "$html/sites"
: > /goaccess-logs/empty.log

# log-file lines for live logs matching the find expression, plus their
# decompressed *.gz archives for proxy host sites (source "23,42")
log_files() {
  local source=$1; shift
  find "$goan_log_path" -maxdepth 1 -type f \( "$@" \) ! -name '*.gz' ! -name '*_error.log*' | sort | while read -r f; do
    echo "log-file $f"
    [[ "${SKIP_ARCHIVED_LOGS,,}" == "true" || ! "$source" =~ ^[0-9,]+$ ]] && continue
    find "$goan_log_path" -maxdepth 1 -type f -name "$(basename "$f").*gz" | sort | while read -r gz; do
      out="$archives/$(basename "${gz%.gz}")"
      [[ -e "$out" ]] || zcat -f "$gz" > "$out"
      echo "log-file $out"
    done
  done
}

db_path=$DB_PATH
id=0
names=" "
site_map=""
port_map=""
links=""
switcher=""
excluded=" $(echo ${EXCLUDE_HOSTS}) "
used=" $(for entry in ${SITES}; do echo "${entry#*=}"; done | tr ',\n' '  ') "
# every proxy host not used by SITES, named after its first domain
hosts=$(find /opt/proxy_host -maxdepth 1 -name '[0-9]*.conf' 2>/dev/null | while read -r f; do
  host_id=$(basename "$f" .conf)
  [[ "$used" == *" $host_id "* ]] && continue
  echo "$(awk '$1 == "server_name" { sub(/;$/, "", $2); print $2; exit }' "$f")=$host_id"
done | sort)
for entry in "all=*" "redirection=redirection" "default=default" ${SITES} ${hosts}; do
  name=${entry%%=*}; source=${entry#*=}
  if [[ "$name" != all && ( "$excluded" == *" $name "* || "$excluded" == *" $source "* ) ]]; then
    continue
  fi
  if [[ ! "$name" =~ ^[A-Za-z0-9._~:@/*-]+$ ]]; then
    echo "SKIPPING SITE '$name' ($source): use only A-Z a-z 0-9 . _ ~ : @ / * -"
    continue
  fi
  if [[ "$names" == *" $name "* ]]; then
    echo "SKIPPING SITE '$name' ($source): name already used (all, redirection and default are built in)"
    continue
  fi
  names+="$name "
  port=$((7890 + id))
  goan_config="$conf_dir/$id.conf"
  out="$html/$id/index.html"
  mkdir -p "$html/$id"
  case "$source" in
    default)     fmt=$fmt_redirection; files=$(log_files "$source" -name 'fallback_access.log' -o -name 'fallback_http_access.log') ;;
    redirection) fmt=$fmt_redirection; files=$(log_files "$source" -name 'redirection*host-*.log' -o -name 'dead-host*.log') ;;
    \*)          fmt=$fmt_npm;         files=$(log_files "$source" -name 'proxy*host-*_access.log') ;;
    *)           fmt=$fmt_npm;         files=$(IFS=','; for i in $source; do log_files "$source" -name "proxy-host-${i}_access.log"; done) ;;
  esac
  [[ -z "$files" && "$source" =~ ^(redirection|default)$ ]] && continue
  {
    echo "time-format %T"
    echo "date-format %d/%b/%Y"
    echo "log-format $fmt"
    echo "port $port"
    echo "real-time-html true"
    echo "no-progress true"
    echo "output $out"
    echo "html-report-title $name"
    for db in City ASN Country; do echo "geoip-database /goaccess-config/GeoLite2-$db.mmdb"; done
    (IFS=$', \n\t'; for ip in ${EXCLUDE_IPS}; do echo "exclude-ip $ip"; done)
    # keeps goaccess running when a site has no log yet
    echo "log-file /goaccess-logs/empty.log"
    echo "$files"
  } > "$goan_config"
  echo "SITE $name ($source): $(grep -c '^log-file /opt\|^log-file /goaccess-logs/archives' "$goan_config") log files, websocket $port"

  echo "<!doctype html><meta http-equiv=refresh content=2><p>$name: loading...</p>" > "$out"
  if [[ -n "$db_path" ]]; then
    DB_PATH="$db_path/${name//[^A-Za-z0-9._-]/_}"
    mkdir -p "$DB_PATH"
  fi
  runGoAccess

  # "\\" reaches map as "\", which makes it read the name literally (even
  # "default" or "~..."); a single "\" would be eaten by nginx's parser (\r, \t, \n)
  site_map+="    \\\\$name $id;"$'\n'
  port_map+="    $id $port;"$'\n'
  links+="<li><a href=\"/?host=$name\">$name</a> <small>$source</small></li>"
  switcher+="\"$name\", "
  id=$((id + 1))
done

cat > /etc/nginx/nginx.conf <<NGINX
pid /tmp/nginx.pid;
error_log /dev/stderr warn;
events { worker_connections 1024; }
http {
  include /etc/nginx/mime.types;
  access_log off;
  absolute_redirect off;
  map \$http_upgrade \$goan_kind { websocket "socket"; default "web"; }
  # ?host=name -> site id; no host -> all (id 0), unknown host -> site list
  map \$arg_host \$goan_site {
    "" 0;
    default sites;
$site_map  }
  map \$goan_site \$goan_port {
    default "";
$port_map  }
  server {
    listen 7880 default_server;
    root /var/www/html;
    index index.html;
    location = / {
      #goan_authbasic
      try_files /nonexistent @\$goan_kind;
    }
    location = /sites { return 301 /sites/; }
    location ^~ /sites/ {
      #goan_authbasic
    }
    # links from the one-path-per-site days: /key/ -> /?host=key
    location ~ ^/([^/]+)/?\$ { return 302 /?host=\$1; }
    location @web {
      rewrite ^ /\$goan_site/index.html break;
      sub_filter 'WebSocket(str)' 'WebSocket(window.location.href.split("#")[0].replace(window.location.protocol, window.location.protocol == "https:" ? "wss://" : "ws://"))';
      sub_filter '</body>' '<script src="/sites/switcher.js"></script></body>';
      sub_filter_once on;
    }
    location @socket {
      if (\$goan_port = "") { return 404; }
      proxy_pass http://127.0.0.1:\$goan_port;
      proxy_http_version 1.1;
      proxy_set_header Upgrade \$http_upgrade;
      proxy_set_header Connection "Upgrade";
      proxy_read_timeout 1d;
      proxy_send_timeout 1d;
    }
  }
}
NGINX
nginx_basic_auth

echo "<!doctype html><title>GoAccess</title><style>body{font-family:sans-serif}</style><ul>$links</ul>" > "$html/sites/index.html"
# turns the report title into a menu of every site
cat > "$html/sites/switcher.js" <<JS
var GOAN_SITES = [${switcher%, }];
JS
cat >> "$html/sites/switcher.js" <<'JS'
(function () {
  var title = document.getElementById("report-title");
  if (!title || GOAN_SITES.length < 2) return;
  var current = new URLSearchParams(location.search).get("host") || "all";
  var select = document.createElement("select"), longest = 0;
  GOAN_SITES.forEach(function (name) {
    var selected = name === current, option = new Option(name, name, selected, selected);
    // the open list takes the title's (theme) background instead of the browser's white
    option.style.background = "inherit";
    select.add(option);
    longest = Math.max(longest, name.length);
  });
  select.setAttribute("aria-label", "Site");
  select.style.cssText = "font:inherit;color:inherit;background:inherit;border:0;cursor:pointer";
  // 20% wider than the longest name, plus room for the arrow
  select.style.width = (longest * 1.2 + 2) + "ch";
  select.onchange = function () {
    location.href = select.value === "all" ? "/" : "/?host=" + select.value;
  };
  title.textContent = "";
  title.appendChild(select);
})();
JS

nginx -t || exit 1
nginx -g 'daemon off;' &
# exit (and let docker restart us) as soon as nginx or any goaccess dies
wait -n
