# hello-web: a tiny web site on a small, non-root nginx image.
FROM nginx/nginx-unprivileged:1.30-alpine
COPY index.html /usr/share/nginx/html/index.html
USER 101
EXPOSE 8080
CMD ["nginx", "-g", "daemon off;"]
