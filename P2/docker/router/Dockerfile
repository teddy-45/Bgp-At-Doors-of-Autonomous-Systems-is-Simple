FROM alpine:3.22

RUN apk add --no-cache frr

RUN sed -i \
        -e 's/^bgpd=no$/bgpd=yes/' \
        -e 's/^ospfd=no$/ospfd=yes/' \
        -e 's/^isisd=no$/isisd=yes/' \
        /etc/frr/daemons

COPY --chown=frr:frr docker/router/confs/frr.conf /etc/frr/frr.conf
RUN chmod 640 /etc/frr/frr.conf

# GNS3 selects the router script and mode through its node start command.
COPY scripts/ /opt/p2/
CMD ["/bin/sh", "-c", "/usr/lib/frr/frrinit.sh start && exec tail -f /dev/null"]
