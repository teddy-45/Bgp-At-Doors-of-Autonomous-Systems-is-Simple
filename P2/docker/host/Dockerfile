FROM alpine:3.22

# Full ip commands, including address replace and detailed interface inspection.
RUN apk add --no-cache iproute2

# GNS3 selects the appropriate host script through its node start command.
COPY scripts/ /opt/p2/
CMD ["tail", "-f", "/dev/null"]
