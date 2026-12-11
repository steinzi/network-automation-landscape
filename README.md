[![Build and Deploy](https://github.com/steinzi/network-automation-landscape/actions/workflows/deploy.yml/badge.svg?branch=main)](https://github.com/steinzi/network-automation-landscape/actions/workflows/deploy.yml)
![Network Automation Landscape Temp Logo](https://raw.githubusercontent.com/steinzi/network-automation-landscape/main/docs/screenshots/logo-white.png)


# Network Automation LANDSCAPE
![Network Automation Landscape](https://raw.githubusercontent.com/steinzi/network-automation-landscape/main/docs/screenshots/landscape1.png)
Live at: [https://steinzi.com/network-automation-landscape/](https://steinzi.com/network-automation-landscape/)

This is a collection of resources for network automation. It is a work in progress and is not complete. It is intended to be a starting point for network engineers who are interested in network automation but are not sure where to start. It is also intended to be a resource for network engineers who are already familiar with network automation but are looking for additional resources.

Explore groups tools by operator task. For example, Network services covers DNS and DHCP, routing and peering, and cloud reachability. Telemetry and observability covers collectors, packet and flow analysis, active measurements, and alerting. Each product has one primary card. You can also search by command name, such as TShark for Wireshark or mlr for Miller.

## Research

The [network operator field guide](docs/practical-tools-review-2026-12.md) includes reproducible DuckDB queries, a DNS-to-CSV example, and Explore cards for tools ranging from DHCP provisioning to cable design.

The December 2026 tooling gap review identifies 50 candidates for the landscape and recommends 12 to add first. [Read the research report](docs/tooling-gap-review-2026-12.md).

The companion review compares MCP and A2A gateways and agent directories, with five additions prioritized for network operators. [Read the MCP and A2A review](docs/mcp-a2a-gateway-review-2026-12.md).

# For Developers 

This is just a landscape generated with [cncf/landscape2](https://github.com/cncf/landscape2).

- The `main` branch contains the output of the `landscape2 new` command plus our modified data regarding network automation resources.
- The `build` branch contains the output of the `landscape2 build` command, which is served by GitHub Pages at <https://steinzi.com/network-automation-landscape/>.
- The [deployment workflow](.github/workflows/deploy.yml) validates the source, builds the landscape and field guides, and publishes the result to the `build` branch on every push to `main`.

For more details refer to the [cncf/landscape2](https://github.com/cncf/landscape2) repository for more information on getting started.

## Local developer installation quick start:

### Pre-built binaries

Binary downloads of the landscape2 CLI tool can be found in the [releases page](https://github.com/cncf/landscape2/releases).

#### Install via Homebrew

```bash
brew install cncf/landscape2/landscape2
```

#### build and serve the landscape locally:
This serves the landscape on `http://127.0.0.1:8000`.
```bash
landscape2 build --data-file data.yml --settings-file settings.yml --guide-file guide.yml --games-file games.yml --logos-path logos --output-dir build
sh scripts/build-site-extras.sh build  # requires pandoc
landscape2 serve --landscape-dir build
```

## Contributing

All contributions are welcome. Nothing is written in stone.

Just edit the `data.yml` file and submit a pull request. The data is in YAML format and is easy to read and edit.


Best
Steinzi
