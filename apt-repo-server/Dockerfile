FROM debian:stable-slim

# Install tools: dpkg-dev (for index generation) and nginx (for serving)
RUN apt-get update && \
    apt-get install -y dpkg-dev nginx && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html

# Nginx Configuration
RUN rm /etc/nginx/sites-enabled/default
COPY nginx.conf /etc/nginx/sites-enabled/default

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
