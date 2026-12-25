SHELL := /bin/bash

.PHONY: load clean

load:
	@set -eo pipefail; \
	for part in P1 P2 P3; do \
		unzip -p "$$part/$$part.gns3project" "$$part-images.tar" | docker load; \
	done

clean:
	@set -e; \
	for image in badass-{host,router}:p{1,2,3}; do \
		if docker image inspect "$$image" >/dev/null 2>&1; then \
			docker image rm "$$image"; \
		fi; \
	done
