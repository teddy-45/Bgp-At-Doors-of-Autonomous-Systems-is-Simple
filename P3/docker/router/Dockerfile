FROM alpine:3.22

# Same FRR services as P2. GNS3 selects the router at startup.
RUN apk add --no-cache frr iproute2 && sed -i -e 's/^bgpd=no$/bgpd=yes/' \
    -e 's/^ospfd=no$/ospfd=yes/' -e 's/^isisd=no$/isisd=yes/' /etc/frr/daemons
COPY docker/router/confs/ /opt/p3/confs/
COPY scripts/router.sh /opt/p3/router.sh
CMD ["/bin/sh"]
