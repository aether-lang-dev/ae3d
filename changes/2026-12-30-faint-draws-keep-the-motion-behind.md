### A see-through draw no longer gives its motion to what shows through it

Every blended draw wrote its motion vector over the one behind it, however little it hid. A puff of spray that hid 2 percent of a wall gave the wall the puff's motion, and the temporal passes looked for the wall's last picture where the puff had been. A blended draw now writes its motion only where it hides more than half of a pixel. A program's own shader gets the same with a `vec4` at location 1 whose last part is 1 or 0; a `vec2` there works as before.
