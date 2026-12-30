FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      bash coreutils cowsay fortune-mod fortunes-min netcat-openbsd \
    && rm -rf /var/lib/apt/lists/* \
    && install -d -o 10001 -g 10001 /work
ENV PATH="/usr/games:${PATH}"
COPY wisecow-app/LICENSE /opt/wisecow/LICENSE
COPY --chmod=0555 wisecow-app/wisecow.sh /opt/wisecow/wisecow.sh
WORKDIR /work
USER 10001:10001
EXPOSE 4499
CMD ["/opt/wisecow/wisecow.sh"]
