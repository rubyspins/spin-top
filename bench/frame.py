import time

FRAMES, WARM, MODELS, SEARCHES = 300, 60, 1000, 20
COLUMNS, ROWS, FAR = 19, 21, 9999
DX, DY = (0, -1, 0, 1), (-1, 0, 1, 0)
HALF = """##########
#o.......#
#.##.###.#
#.........
#.##.#.###
#....#...#
####.###.#
####.#....
####.#.##-
    ...#==
####.#.###
####.#....
####.#.###
#........#
#.##.###.#
#o.#......
##.#.#.###
#....#...#
#.######.#
#.........
##########""".split("\n")


def whole(number):
    number *= 1000
    return int(number + 0.5) if number >= 0 else -int(0.5 - number)


class Screen:
    def __init__(self):
        self.list = []

    def start(self):
        self.list.clear()

    def clear(self, color):
        self.list.append(1)
        self.list.append(color)

    def place(self, x, y, z):
        add = self.list.append
        add(whole(x))
        add(whole(y))
        add(whole(z))

    def mesh(self, mesh, x, y, z, turn_x=0.0, turn_y=0.0, turn_z=0.0, scale=1.0):
        self.list.append(5)
        self.list.append(mesh)
        self.place(x, y, z)
        self.place(turn_x, turn_y, turn_z)
        self.list.append(whole(scale))

    def checksum(self):
        total = 7
        for number in self.list:
            total = (total * 31 + number) & 0xFFFFFF
        return total


class Model:
    __slots__ = ("x", "y", "z", "speed_x", "speed_z", "turn")

    def __init__(self, index):
        self.x = index % 32 - 16.0
        self.y = index // 32 % 4 * 1.0
        self.z = index // 128 * 2 - 8.0
        self.speed_x = (index * 7 % 13 - 6) * 0.01
        self.speed_z = (index * 5 % 11 - 5) * 0.01
        self.turn = index * 0.1

    def step(self):
        self.x += self.speed_x
        self.z += self.speed_z
        if self.x < -16 or self.x > 16:
            self.speed_x = -self.speed_x
        if self.z < -16 or self.z > 16:
            self.speed_z = -self.speed_z
        self.turn += 0.02


class Models:
    def __init__(self):
        self.models = [Model(index) for index in range(MODELS)]
        self.screen = Screen()

    def frame(self, _number):
        screen = self.screen
        screen.start()
        screen.clear(0x101830)
        for model in self.models:
            model.step()
            screen.mesh(0, model.x, model.y, model.z, turn_x=model.turn, turn_y=model.turn)
        return screen.checksum()


class Maze:
    def __init__(self):
        self.cells = "".join(half + half[8::-1] for half in HALF)

    def cell(self, column, row):
        return "#" if row < 0 or row >= ROWS else self.cells[row * COLUMNS + column % COLUMNS]

    def is_open(self, column, row, den):
        cell = self.cell(column, row)
        return cell != "#" and (den or (cell != "-" and cell != "="))

    def distances(self, column, row, den):
        steps = [FAR] * (COLUMNS * ROWS)
        steps[row * COLUMNS + column] = 0
        queue = [row * COLUMNS + column]
        index = 0
        while index < len(queue):
            here = queue[index]
            index += 1
            for way in range(4):
                x = (here % COLUMNS + DX[way]) % COLUMNS
                y = here // COLUMNS + DY[way]
                if not self.is_open(x, y, den) or steps[y * COLUMNS + x] != FAR:
                    continue
                steps[y * COLUMNS + x] = steps[here] + 1
                queue.append(y * COLUMNS + x)
        return steps


class Paths:
    def __init__(self):
        self.maze = Maze()
        self.places = [i for i in range(COLUMNS * ROWS) if self.maze.is_open(i % COLUMNS, i // COLUMNS, False)]

    def frame(self, number):
        total = 0
        for search in range(SEARCHES):
            place = self.places[(number * SEARCHES + search) % len(self.places)]
            for steps in self.maze.distances(place % COLUMNS, place // COLUMNS, False):
                total = (total * 31 + steps) & 0xFFFFFF
        return total


def measure(name, work):
    total = worst = 0.0
    checksum = 7
    for number in range(WARM + FRAMES):
        start = time.perf_counter()
        checksum = (checksum * 31 + work.frame(number)) & 0xFFFFFF
        took = (time.perf_counter() - start) * 1000
        if number >= WARM:
            total += took
            worst = max(worst, took)
    print(name, total / FRAMES, worst, checksum)


measure("models", Models())
measure("paths", Paths())
