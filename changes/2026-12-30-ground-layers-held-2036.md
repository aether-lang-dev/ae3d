### A ground's layers take room on the device for the pictures they have

A material's ground layers, and those laid over a surface (`ae3d.topcoat`), always
took eight pictures of the largest one's size: four colours and four normal maps,
those missing made of flat colour and those past the last layer copied from the first
(#2036).

- The array holds each file once, and nothing for a layer without a colour or a normal
  map. Two layers of a colour alone take a quarter of what they did.
- The picture of layers that all have their maps is the same to the byte. A layer with
  no normal map is level now; it leaned by a 255th before.
