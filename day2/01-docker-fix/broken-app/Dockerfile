# This image is broken on purpose. Find out why, then fix it.
FROM nginx/nginx-unprivileged:1.30-alpine
COPY index.html /usr/share/nginx/html/index.html
USER 101
EXPOSE 8080
CMD ["nginx", "-c", "/etc/nginx/site.conf", "-g", "daemon off;"]
