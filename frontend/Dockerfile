FROM nginx:alpine

# Custom Nginx proxy configuration code apply karne
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Content web server directory madhe copy karne
COPY index.html /usr/share/nginx/html/
COPY frontend.js /usr/share/nginx/html/

EXPOSE 80
