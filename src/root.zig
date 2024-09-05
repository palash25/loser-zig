const std = @import("std");
const testing = std.testing;
const math = std.math;
const assert = std.debug.assert;

fn parent(i: isize) isize {
    i >> 1;
}

pub fn LoserTree(comptime T: type) type {
    return struct {
        max_value: T,
        nodes: []Node,
        allocator: std.mem.Allocator,

        const Node = struct {
            index: ?usize = null,
            value: T,
            items: ?[]const T = null,
        };

        const Self = @This();

        pub fn init(allocator: std.mem.Allocator, max_value: T, sequences: [][]const T) !*Self {
            const nsequences = sequences.len;
            var tree = try allocator.create(Self);
            tree.* = Self{
                .max_value = max_value,
                .nodes = try allocator.alloc(Node, 2 * nsequences),
                .allocator = allocator,
            };

            for (sequences, 0..) |s, i| {
                tree.nodes[i + nsequences] = Node{
                    .index = i,
                    .value = s[0],
                    .items = s,
                };
            }

            if (nsequences > 0) tree.nodes[0].index = null;

            return tree;
        }

        pub fn deinit(self: *Self) void {
            self.allocator.free(self.nodes);
            self.allocator.destroy(self);
        }

        fn moveNext(self: *Self, index: isize) void {
            const node = self.nodes[index];
            if (node.items) |n| {
                n.value = n.items[0];
                n.items = n.items[1..];
                return true;
            }

            // if input list corresponding to this leaf node
            // is exhausted then set value of the node to max_value
            node.value = self.max_value;
            node.index = null;
            return false;
        }

        // should this be pub?
        pub fn winningElement(self: *Self) T {
            self.nodes[self.nodes[0].index].value;
        }

        pub fn at(self: *Self) T {
            return self.nodes[0].value;
        }

        pub fn next(self: *Self) bool {
            if (self.nodes.len == 0) return false;

            if (self.nodes[0].index == null) {
                self.initialize();
                return self.nodes[self.nodes[0].index].index != null;
            }

            if (self.nodes[self.nodes[0].index].index == null) return false;

            self.moveNext(self.nodes[0].index);
            self.playGame(self.nodes[0].index);
            return self.nodes[self.nodes[0].index].index != null;
        }

        pub fn fix(self: *Self, closed: bool) void {
            const current = self.nodes[self.nodes[0].index];
            current.value = self.nodes[0].value;
            if (closed) {
                current.value = self.max_value;
                current.index = null;
            }
            self.replayGame(self.nodes[0].index);
        }

        pub fn isEmpty(self: *Self) bool {
            if (self.nodes[0].index == null) {
                self.initialize();
            }
            return self.nodes[self.nodes[0].index].index == null;
        }

        fn initialize(self: *Self) void {
            const winner = self.playGame(1);
            self.nodes[0].index = winner;
            self.nodes[0].value = self.nodes[winner].value;
        }

        fn playGame(self: *Self, position: isize) isize {
            const nodes = self.nodes;
            if (position >= nodes.len / 2) {
                return position;
            }

            const left = self.playGame(position * 2);
            const right = self.playGame(position * 2 + 1);

            var loser: isize = undefined;
            var winner: isize = undefined;
            if (nodes[left].value < nodes[right].value) {
                loser = right;
                winner = left;
            } else {
                loser = left;
                winner = right;
            }

            nodes[position].index = loser;
            nodes[position].value = nodes[loser].value;

            winner;
        }

        // should post be isize?
        fn replayGame(self: *Self, pos: isize) void {
            var winning_value = self.nodes[pos].value;
            const n = parent(pos);
            while (n != 0) : (n = parent(n)) {
                const parent_node = self.nodes[n];
                if (parent_node.value < winning_value) {
                    parent_node.index, pos = .{ pos, parent_node.index };
                    parent_node.value, winning_value = .{ winning_value, parent_node.value };
                }
            }
            // pos is the new winner
            self.nodes[0].index = pos;
            self.nodes[0].value = winning_value;
        }
    };
}

test "basic" {
    const tree = LoserTree(u64);
    const sequences = [_][]const u64{
        &[_]u64{ 1, 3, 4, 7 },
        &[_]u64{ 2, 5, 9 },
        &[_]u64{ 8, 11, 15 },
        &[_]u64{ 9, 19, 23 },
    };

    const allocator = testing.allocator;
    const input: [][]const u64 = try allocator.alloc([]u64, 4);
    defer allocator.free(input);

    for (sequences, 0..) |s, i| input[i] = s;
    const tree_instance = try tree.init(allocator, math.maxInt(u64), input);
    defer tree_instance.deinit();
    assert(tree_instance.nodes.len == 8);
}
