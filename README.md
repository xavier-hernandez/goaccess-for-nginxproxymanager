```
07/13/2024

Due to the other priorities and projects I will be updating this code at least once a month
```
# GoAccess for Nginx Proxy Manager Logs
  
Still in development... You might need to wait a bit if you have a large amount of logs for it to parse.

**Parses the following log types:**
- NPM
- NPM Redirection
- NPM Error
- Traefik
- Caddy
- Load your own custom config as well to parse other logs
 
<br/>

![Alt text](https://i.ibb.co/fNj9Dcy/goaccess1.jpg "GoAccess Dashboard")

**Dependencies:**
- GoAccess version: v1.12
- GeoLite2-City.mmdb  (2026-11-25)
- GeoLite2-Country.mmdb  (2026-11-25)
- GeoLite2-ASN.mmdb  (2026-11-25)

---

## **Docker**
- Image: https://hub.docker.com/r/xavierh/goaccess-for-nginxproxymanager
- OS/ARCH
  - linux/amd64
  - linux/arm/v7
  - linux/arm64/v8
- ARM also available from Just5KY - [justsky/goaccess-for-nginxproxymanager](https://hub.docker.com/r/justsky/goaccess-for-nginxproxymanager)
- Tags: https://hub.docker.com/r/xavierh/goaccess-for-nginxproxymanager/tags
  - stable - xavierh/goaccess-for-nginxproxymanager:latest
  - latest stable development - xavierh/goaccess-for-nginxproxymanager:develop

## **GHCR Images**
- Look under packages on github for the latest

## **Github Repo**   
- https://github.com/xavier-hernandez/goaccess-for-nginxproxymanager

---


```yml

services:
    goaccess:
        image: 'xavierh/goaccess-for-nginxproxymanager:latest'
        container_name: goaccess
        restart: always
        ports:
            - '7880:7880'
        environment:
            - TZ=America/New_York         
            - SKIP_ARCHIVED_LOGS=False #optional
            - DEBUG=False #optional
            - BASIC_AUTH=False #optional
            - BASIC_AUTH_USERNAME=user #optional
            - BASIC_AUTH_PASSWORD=pass #optional   
            - EXCLUDE_IPS=127.0.0.1 #optional - comma delimited 
            - LOG_TYPE=NPM #optional - more information below
            - ENABLE_BROWSERS_LIST=True #optional - more information below
            - CUSTOM_BROWSERS=Kuma:Uptime,TestBrowser:Crawler #optional - comma delimited, more information below
            - HTML_REFRESH=5 #optional - Refresh the HTML report every X seconds. https://goaccess.io/man
            - KEEP_LAST=30 #optional - Keep the last specified number of days in storage. https://goaccess.io/man
            - PERSIST=True #optional - Persist parsed data to disk. https://goaccess.io/man
            - RESTORE=True #optional - #Load previously stored data from disk. https://goaccess.io/man
            - DB_PATH=/var/cache/goaccess #optional - Path where on-disk database files are stored. Default: /tmp. https://goaccess.io/man
            - PROCESSING_THREADS=1 #optional - This parameter sets the number of concurrent processing threads in the program's execution, affecting log data analysis, typically adjusted based on CPU cores. Default is 1. https://goaccess.io/man
        volumes:
        - /path/to/host/nginx/logs:/opt/log:ro
        - /path/to/host/custom:/opt/custom:ro #optional, required if using log_type = CUSTOM
        - goaccess_cache:/var/cache/goaccess #optional, required if using DB_PATH

volumes:
  goaccess_cache:
    driver: local
```
If you have permission issues, you can add PUID and PGID with the correct user id that has read access to the log files.
```yml

services:
    goaccess:
        image: 'xavierh/goaccess-for-nginxproxymanager:latest'
        container_name: goaccess
        restart: always
        ports:
            - '7880:7880'
        environment:
            - PUID=0
            - PGID=0
            - TZ=America/New_York         
            - SKIP_ARCHIVED_LOGS=False #optional
            - DEBUG=False #optional
            - BASIC_AUTH=False #optional
            - BASIC_AUTH_USERNAME=user #optional
            - BASIC_AUTH_PASSWORD=pass #optional   
            - EXCLUDE_IPS=127.0.0.1 #optional - comma delimited 
            - LOG_TYPE=NPM #optional - more information below
            - ENABLE_BROWSERS_LIST=True #optional - more information below
            - CUSTOM_BROWSERS=Kuma:Uptime,TestBrowser:Crawler #optional - comma delimited, more information below
            - HTML_REFRESH=5 #optional - Refresh the HTML report every X seconds. https://goaccess.io/man
            - KEEP_LAST=30 #optional - Keep the last specified number of days in storage. https://goaccess.io/man
            - PERSIST=True #optional - Persist parsed data to disk. https://goaccess.io/man
            - RESTORE=True #optional - #Load previously stored data from disk. https://goaccess.io/man
            - DB_PATH=/var/cache/goaccess #optional - Path where on-disk database files are stored. Default: /tmp. https://goaccess.io/man
            - PROCESSING_THREADS=1 #optional - This parameter sets the number of concurrent processing threads in the program's execution, affecting log data analysis, typically adjusted based on CPU cores. Default is 1. https://goaccess.io/man
        volumes:
        - /path/to/host/nginx/logs:/opt/log:ro
        - /path/to/host/custom:/opt/custom:ro #optional, required if using log_type = CUSTOM
        - goaccess_cache:/var/cache/goaccess #optional, required if using DB_PATH

volumes:
  goaccess_cache:
    driver: local
```

| Parameter | Function |
|-----------|----------|
| `-e SKIP_ARCHIVED_LOGS=True/False`         |   (Optional) Defaults to False. Set to True to skip archived logs, i.e. proxy-host*.gz     |
| `-e DEBUG=True/False`         |   (Optional) Displays more information in the docker logs. This mode also checks logs for parsing errors.     |
| `-e BASIC_AUTH=True/False`         |   (Optional) Defaults to False. Set to True to enable nginx basic authentication.  Docker container needs to stopped or restarted each time this flag is modified. This allows for the .htpasswd file to be changed accordingly.   |
| `-e BASIC_AUTH_USERNAME=user`         |   (Optional) Requires BASIC_AUTH to bet set to True.  Username for basic authentication.     |
| `-e BASIC_AUTH_PASSWORD=pass`         |   (Optional) Requires BASIC_AUTH to bet set to True.  Password for basic authentication.     |
| `-e EXCLUDE_IPS=`         |   (Optional) IP Addresses or range of IPs delimited by comma refer to https://goaccess.io/man. For example: 192.168.0.1-192.168.0.100 or 127.0.0.1,192.168.0.1-192.168.0.100   |
| `-e INCLUDE_PROXY_HOSTS=`         |   (Optional) Only consume the list of provided proxy hosts. This is a comma separated list containing the proxy host number for example "11,21". This would consume proxy-host-11_access.log* and proxy-host-21_access.log* . The host number can be found right clicking on the 3 dots on the proxy host line in the GUI.  |
| `-e SITES=`         |   (Optional) One report per site in a single container: mount NPM's proxy_host folder at /opt/proxy_host and each proxy host is served at http://localhost:7880/?host=blog.example.com. SITES groups or renames them, for example "shop=21,22". LOG_TYPE is ignored in this mode. More information below.  |
| `-e EXCLUDE_HOSTS=`         |   (Optional) Only with SITES or /opt/proxy_host: site names or proxy host ids that get no report. |
| `-e LOG_TYPE=`         |   (Optional) By default the configuration will be set to read NPM logs. Options are: CUSTOM, NPM, NPM+R, TRAEFIK, NCSA_COMBINED, CADDY_V1. More information below.|
| `-e LOG_TYPE_FILE_PATTERN=`         |   (Optional) Only to be used with LOG_TYPE=NCSA_COMBINED or CADDY_V1. This parameter will pass along the file type you are trying match. For example you can pass -e LOG_TYPE_FILE_PATTERN="*.log" or -e LOG_TYPE_FILE_PATTERN="access.log". The default is *.log. Please keep it simple as I have not tested this completely. Use at your own RISK! |
| `-e LANG=zh_CN.UTF-8 -e LANGUAGE=zh_CN.UTF-8`         |   (Optional) Language localization added. GoAccess only has a few translations available. Please visit https://github.com/allinurl/goaccess/tree/master/po to see the translations available. <br/><br/>**Current Translations**<br/>de - German<br/>es - Spanish<br/>fr - French<br/>it - Italian<br/>ja - Japanese<br/>ko - Korean<br/>pt_BR - Portuguese (Brazil)<br/>ru - Russian<br/>sv - Swedish<br/>uk - English (United Kingdom)<br/>zh_CN - Chinese - Simplified|
| `-e ENABLE_BROWSERS_LIST=True/False`         |   (Optional) Defaults to False. Set to true if you would like to enable the [goaccess browsers.list](https://github.com/allinurl/goaccess/blob/master/config/browsers.list) file.     |
| `-e CUSTOM_BROWSERS=`         |   - (Optional) Consumes the list of provided custom browsers. This is a comma separated list containing the custom browser(s) in the format `Browser:Browser_category`.<br/>- If your custom browser is already defined in the default `browsers.list` file, it will not be added. However, the `Browser_category` can be reused.<br/><br/> CUSTOM_BROWSERS list example: `Kuma:Crawlers,TestBrowser:Crawlers,Kuma:Uptime,Discordbot:Crawlers`<br/><br/>For the example above, only `Kuma:Crawlers` and `TestBrowser:Crawlers` will be appended to the `browsers.list` file. <br/><br/>`Kuma:Uptime` is ignored as the browser `Kuma` has already been defined in `Kuma:Crawlers`. `Discordbot:Crawlers` is ignored as the browser `Discordbot` is already defined in the [default browsers.list file](https://github.com/allinurl/goaccess/blob/master/config/browsers.list)<br/><br/>Note for users using CUSTOM LOG_TYPE:<br/><br/>If your `goaccess.conf` file references a browsers.list file other than the one located in the `/goaccess-config/ directory`, the CUSTOM_BROWSERS variable will be ignored.    |
| `-e HTML_REFRESH=`         |   (Optional) Refresh the HTML report every X seconds. https://goaccess.io/man |
| `-e KEEP_LAST=`         |   (Optional) Keep the last specified number of days in storage. https://goaccess.io/man|
| `-e PERSIST=True/False` |   (Optional) Persist parsed data to disk. https://goaccess.io/man|
| `-e RESTORE=True/False` |   (Optional) Load previously stored data from disk. https://goaccess.io/man|
| `-e DB_PATH=` |   (Optional) Path where on-disk database files are stored. Default: /tmp. https://goaccess.io/man|
| `-e PROCESSING_THREADS=` | (Optional) This parameter sets the number of concurrent processing threads in the program's execution, affecting log data analysis, typically adjusted based on CPU cores. Default is 1.
  

# **Additional environment information**  
` -e LOG_TYPE=`  
- Options:
  - CUSTOM
    - this feature will load your own configuration
    - an additional volume must be included
      - /path/to/host/custom:/opt/custom
    - volume should include
        - goaccess.conf
          - this is your custom config
          - container will exit if no file is found
          - leave the default port number at 7890
    - environment parameters that will not work and will be ignored
      - SKIP_ARCHIVED_LOGS
      - EXCLUDE_IPS
  - NPM (default if variable is empty or not included)
    - the following file(s) are read and parsed.
      - proxy-host-*_access.log.gz
      - proxy-host-*_access.log
      - proxy\*host-*.log
  - NPM+R
    - a second instance of GOACCESS is created
    - append "/redirection" to the url to access the instance, for example http://localhost:7880/redirection/
    - the following file(s) are read and parsed: 
      - redirection\*host-\*.log*.gz
      - redirection\*host-\*.log
      - fallback_access.log\*.gz
      - fallback_access.log
      - dead-host\*.log*.gz
      - dead-host*.log
  - NPM+ALL
    - a second and third instance of GOACCESS are created
      - append "/redirection" to the url to access the instance, for example http://localhost:7880/redirection/
        - the following file(s) are read and parsed.
          - redirection\*host-*.log*.gz
          - redirection\*host-*.log
      - append "/error" to the url to access the instance, for example http://localhost:7880/error/
        - the following file(s) are read and parsed.
          - \*_error.log*.gz
          - \*_error.log
        - "error" log files sometimes have inconsistent log types and there isn't a way to process these. GoAccess does process files that have at least 1 error log in the files in the correct format. Viewing the docker container logs will tell you which files have been skipped.
  - TRAEFIK
    - environment parameters that will not work and will be ignored
      - SKIP_ARCHIVED_LOGS
    - the following file(s) are read and parsed.
      - access.log
      - any pattern passed in via LOG_TYPE_FILE_PATTERN will only load *.log files
    - You can also set the following environment variables yourself to override the defaults
      - TIME_FORMAT
      - DATE_FORMAT
      - LOG_FORMAT 
  - CADDY_V1
    - environment parameters that will not work and will be ignored
      - SKIP_ARCHIVED_LOGS
    - by default only access.log is read and parsed
  - NCSA_COMBINED
    - environment parameters that will not work and will be ignored
      - SKIP_ARCHIVED_LOGS
    - by default the following file(s) are read and parsed.
      - *.log
  - NGINX_ACCESS
    - the following file(s) are read and parsed.
      - access.log

` -e SITES=` / `/opt/proxy_host`
- One container, one report per site (NPM logs). Without SITES or /opt/proxy_host nothing changes; with either, `/goan/sites.sh` runs instead of the LOG_TYPE setup and LOG_TYPE is ignored.
- Mount NPM's `/data/nginx/proxy_host` read-only at `/opt/proxy_host`: every proxy host becomes a site named after its first domain, served at `http://localhost:7880/?host=blog.example.com`. Restart the container after adding proxy hosts.
- Built in, read from live logs only (no `*.gz`):
  - `all` at `/`, every proxy host
  - `redirection` redirection and dead hosts
  - `default` requests by IP or for an unknown host (fallback logs)
  - `redirection` and `default` show up once NPM writes their logs.
- `SITES` groups or renames proxy hosts: `name=ids`, separated by spaces or new lines, for example `shop=21,22`. A proxy host used in SITES gets no site of its own. Names use `A-Z a-z 0-9 . _ ~ : @ / * -`, so a wildcard domain like `*.example.com` works.
- `EXCLUDE_HOSTS` lists site names or proxy host ids that get no site, separated by spaces or new lines.
- `SKIP_ARCHIVED_LOGS=True` also skips the `*.gz` archives of the proxy host sites.
- `EXCLUDE_IPS` also accepts one IP or range per line.
- The list of sites is at `/sites/`, and every report's title becomes a menu to switch site.
- BASIC_AUTH, HTML_REFRESH, KEEP_LAST, PROCESSING_THREADS, PERSIST, RESTORE, DB_PATH (one sub-directory per site) and DEBUG work as usual.
- Each site is one GoAccess process, so memory grows with the number of sites.

```yml
    volumes:
      - /path/to/npm/data/logs:/opt/log:ro
      - /path/to/npm/data/nginx/proxy_host:/opt/proxy_host:ro
    environment:
      SITES: shop=21,22
      EXCLUDE_HOSTS: |
        redirection
        test.example.com
      EXCLUDE_IPS: |
        127.0.0.1
        192.168.0.1-192.168.0.100
```


# **LOG FORMATS**
### NPM PROXY LOG FORMAT
```
time-format %T
date-format %d/%b/%Y
log_format [%d:%t %^] %^ %^ %s - %m %^ %v "%U" [Client %h] [Length %b] [Gzip %^] [Sent-to %^] "%u" "%R"
```

### NPM REDIRECTION LOG FORMAT
```
time-format %T
date-format %d/%b/%Y
log_format [%d:%t %^] %s - %m %^ %v "%U" [Client %h] [Length %b] [Gzip %^] "%u" "%R"
```

### NPM ERROR LOG FORMAT
```
time-format %T
date-format %Y/%m/%d
log_format %d %t %^: %v, %^: %h, %^ %v %^"%r" %^
```

### TRAEFIK ACCESS LOG FORMAT
```
time-format %T
date-format %d/%b/%Y
log-format %h %^[%d:%t %^] "%r" %s %b "%R" "%u" %Lm"
```

### NGINX ACCESS LOG FORMAT
```
time-format %T
date-format %d/%b/%Y
log-format %h %^[%d:%t %^] "%r" %s %b "%R" "%u"
```

### CADDY LOG FORMAT
```
time-format %s
date-format %s
date-spec min
log-format CADDY
```

# **Possible/Known Issues** 
- A lot of CPU Usage and 10000 request every second in webUI
  - https://github.com/xavier-hernandez/goaccess-for-nginxproxymanager/issues/38
- If your using NPM to proxy the container you need to turn on websockets support
  - https://github.com/xavier-hernandez/goaccess-for-nginxproxymanager/issues/69
- LOG_TYPE=NPM+ALL
  - "error" log files sometimes have inconsistent log types and there isn't a way to process these. GoAccess does process files that have at least 1 error log in the files in the correct format. Viewing the docker container logs will tell you which files have been skipped.
- Debug=True
  - The version of this application, (GOAN vX), does not get displayed in the left side toolbar on purpose. In debug mode I don't want many customizations.

# **Thanks**
To https://github.com/GregYankovoy for the inspiration, and for their nginx.conf :)

Users:
- Just5KY
- martadinata666 

# **Disclaimer** 
This product includes GeoLite2 data created by MaxMind, available from
<a href="https://www.maxmind.com">https://www.maxmind.com</a>.
