BINARY_NAME := main
MODULE := ./cmd/openapi-to-mcp/
DIST_DIR := dist

PLATFORMS := darwin/amd64 darwin/arm64 linux/amd64 linux/arm64 windows/amd64

.PHONY: build build-all clean test

# Build for current platform
build:
	go build -o $(DIST_DIR)/$(BINARY_NAME) $(MODULE)

# Build for all platforms
build-all: clean
	@for platform in $(PLATFORMS); do \
		GOOS=$${platform%/*}; \
		GOARCH=$${platform#*/}; \
		output_dir=$(DIST_DIR)/$${GOOS}/$${GOARCH}; \
		output=$${output_dir}/$(BINARY_NAME); \
		if [ "$$GOOS" = "windows" ]; then output=$${output}.exe; fi; \
		echo "Building $${output}..."; \
		mkdir -p $${output_dir}; \
		GOOS=$$GOOS GOARCH=$$GOARCH go build -o $${output} $(MODULE); \
	done

clean:
	rm -rf $(DIST_DIR)

test:
	go test ./...
