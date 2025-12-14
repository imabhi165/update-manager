FROM debian:stable-slim
RUN apt-get update && apt-get install -y curl dpkg python3 gzip && apt-get clean

COPY update-test.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/update-test.sh

CMD ["/usr/local/bin/update-test.sh"]
