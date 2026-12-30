### CI on hosts without Vulkan

- Omit eight Vulkan-only suites from the macOS leak shards. Six consumed
  34 seconds of combined leak scans just to skip in run 52683512570.
  The four shards now select 325 suites, down from 333. Linux still runs
  the same Vulkan tests in the same shards.
