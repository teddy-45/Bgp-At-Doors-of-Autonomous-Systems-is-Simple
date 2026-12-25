FROM alpine:3.22

# FRR supplies Zebra, BGP, OSPF, IS-IS, and vtysh.
# Its dependencies include Bash and iproute2.
RUN apk add --no-cache frr

# Enable the required protocols using the supplied daemon configuration.
RUN sed -i \
        -e 's/^bgpd=no$/bgpd=yes/' \
        -e 's/^ospfd=no$/ospfd=yes/' \
        -e 's/^isisd=no$/isisd=yes/' \
        /etc/frr/daemons

# Load the shared baseline without assigning interface IP addresses.
COPY --chown=frr:frr confs/frr.conf /etc/frr/frr.conf
RUN chmod 640 /etc/frr/frr.conf

# Start FRR at container startup, then keep the container alive.
CMD [ "bash", "-c", "/usr/lib/frr/frrinit.sh start && exec tail -f /dev/null" ]
