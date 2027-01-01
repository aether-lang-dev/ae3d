### Repeated ground maps (#2273)

- Vulkan now reuses a ground map across layers of the same material. A picture
  offered once from memory reaches every slot, including a normal that shares
  its source with a colour. A CPU replay of two 2048-square ground arrays
  avoided eight extra PNG decodes. Median preparation fell from 541 to 28 ms
  and from 337 to 34 ms over five trials with identical packed bytes.
