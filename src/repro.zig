const std = @import("std");
const zio = @import("zio");

extern "c" fn write(fd: c_int, buf: [*]const u8, count: usize) isize;

fn trace(msg: []const u8) void {
    _ = write(2, msg.ptr, msg.len);
}

const State = struct {
    parent: std.mem.Allocator,
    mutex: std.Io.Mutex = .init,
    io: std.Io = undefined,

    fn allocator(self: *State) std.mem.Allocator {
        return .{
            .ptr = self,
            .vtable = &.{
                .alloc = alloc,
                .resize = resize,
                .remap = remap,
                .free = free,
            },
        };
    }

    fn alloc(ptr: *anyopaque, len: usize, alignment: std.mem.Alignment, ra: usize) ?[*]u8 {
        const self: *State = @ptrCast(@alignCast(ptr));
        return self.parent.rawAlloc(len, alignment, ra);
    }

    fn resize(ptr: *anyopaque, memory: []u8, alignment: std.mem.Alignment, new_len: usize, ra: usize) bool {
        const self: *State = @ptrCast(@alignCast(ptr));
        return self.parent.rawResize(memory, alignment, new_len, ra);
    }

    fn remap(ptr: *anyopaque, memory: []u8, alignment: std.mem.Alignment, new_len: usize, ra: usize) ?[*]u8 {
        const self: *State = @ptrCast(@alignCast(ptr));
        return self.parent.rawRemap(memory, alignment, new_len, ra);
    }

    fn free(ptr: *anyopaque, memory: []u8, alignment: std.mem.Alignment, ra: usize) void {
        const self: *State = @ptrCast(@alignCast(ptr));
        trace("free: locking\n");
        self.mutex.lockUncancelable(std.Options.debug_io);
        trace("free: locked\n");
        defer self.mutex.unlock(std.Options.debug_io);
        self.parent.rawFree(memory, alignment, ra);
        trace("free: freed\n");
    }
};

fn taskA(state: *State) void {
    trace("A: start\n");
    if (!state.mutex.tryLock()) @panic("taskA: mutex already held");
    defer {
        trace("A: unlock\n");
        state.mutex.unlock(state.io);
    }
    trace("A: locked\n");

    trace("A: openFile\n");
    const file = std.Io.Dir.cwd().openFile(std.Options.debug_io, "/proc/self/exe", .{}) catch {
        trace("A: openFile failed\n");
        return;
    };
    trace("A: opened\n");
    file.close(std.Options.debug_io);
    trace("A: closed\n");
}

fn taskB() void {
    trace("B: run\n");
}

pub fn run(init: std.process.Init) !void {
    var state: State = .{ .parent = init.gpa };
    const rt = try zio.Runtime.init(state.allocator(), .{ .executors = .exact(1) });
    defer rt.deinit();
    const io = rt.io();
    state.io = io;

    var group: std.Io.Group = .init;
    defer group.cancel(io);

    try group.concurrent(io, taskA, .{&state});
    try group.concurrent(io, taskB, .{});
    try group.await(io);

    trace("main: completed\n");
}
