const std = @import("std");
const repro = @import("repro.zig");

pub fn main(init: std.process.Init) !void {
    return repro.run(init);
}
