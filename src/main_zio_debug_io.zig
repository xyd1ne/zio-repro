const std = @import("std");
const zio = @import("zio");

pub const std_options_debug_io = zio.debug_io;

const repro = @import("repro.zig");

pub fn main(init: std.process.Init) !void {
    return repro.run(init);
}
