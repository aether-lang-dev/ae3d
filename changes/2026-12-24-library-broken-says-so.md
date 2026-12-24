### CI says when libae3d is broken for the programs that link it

`vkhost.allocate` named the Vulkan header's own struct in its signature. A
program built against libae3d has no Vulkan header, so once a module every
program imports reached it, 62 of about 80 suites a leg failed to build against
the library and compiled the engine from source instead: the build stage went
from 558 s to 2,446 s and six legs ran out of time without a reason. The
signature takes a bare address now, as contrib.vulkan.vk's calls do.

A suite that cannot be built against the library is named with the compiler's
first error, and a leg fails once more than ten of them cannot
(`AE3D_CI_FALLBACK_MOST`), minutes in rather than at its time limit.
