### Reuse compression kernels within each texture array (#2277)

- Vulkan now builds the BC7 packer once per mip level in an array.
  Colours and normals keep their own mip filters. In a Windows Vulkan
  capture, recording two 66-layer arrays at 256 by 256 took 26 and 27 ms,
  down from 133 and 147 ms. All 13,380,976 compressed bytes across five
  arrays matched, including odd sizes and every mip level.
