use std::time::Instant;

const FRAMES: i64 = 300;
const WARM: i64 = 60;
const MODELS: i64 = 1000;
const SEARCHES: i64 = 20;
const COLUMNS: i64 = 19;
const ROWS: i64 = 21;
const FAR: i64 = 9999;
const DX: [i64; 4] = [0, -1, 0, 1];
const DY: [i64; 4] = [-1, 0, 1, 0];
const HALF: [&str; 21] = [
    "##########", "#o.......#", "#.##.###.#", "#.........", "#.##.#.###", "#....#...#", "####.###.#", "####.#....", "####.#.##-",
    "    ...#==", "####.#.###", "####.#....", "####.#.###", "#........#", "#.##.###.#", "#o.#......", "##.#.#.###", "#....#...#",
    "#.######.#", "#.........", "##########",
];

fn whole(number: f64) -> i64 {
    (number * 1000.0).round() as i64
}

struct Screen {
    list: Vec<i64>,
}

impl Screen {
    fn start(&mut self) {
        self.list.clear();
    }
    fn clear(&mut self, color: i64) {
        self.list.push(1);
        self.list.push(color);
    }
    fn place(&mut self, x: f64, y: f64, z: f64) {
        self.list.push(whole(x));
        self.list.push(whole(y));
        self.list.push(whole(z));
    }
    fn mesh(&mut self, mesh: i64, at: (f64, f64, f64), turn: (f64, f64, f64), scale: f64) {
        self.list.push(5);
        self.list.push(mesh);
        self.place(at.0, at.1, at.2);
        self.place(turn.0, turn.1, turn.2);
        self.list.push(whole(scale));
    }
    fn checksum(&self) -> i64 {
        self.list.iter().fold(7, |sum, number| (sum * 31 + number) & 0xFFFFFF)
    }
}

struct Model {
    x: f64,
    y: f64,
    z: f64,
    speed_x: f64,
    speed_z: f64,
    turn: f64,
}

impl Model {
    fn new(index: i64) -> Box<Model> {
        Box::new(Model {
            x: (index % 32) as f64 - 16.0,
            y: (index / 32 % 4) as f64,
            z: (index / 128 * 2) as f64 - 8.0,
            speed_x: (index * 7 % 13 - 6) as f64 * 0.01,
            speed_z: (index * 5 % 11 - 5) as f64 * 0.01,
            turn: index as f64 * 0.1,
        })
    }
    fn step(&mut self) {
        self.x += self.speed_x;
        self.z += self.speed_z;
        if self.x < -16.0 || self.x > 16.0 {
            self.speed_x = -self.speed_x;
        }
        if self.z < -16.0 || self.z > 16.0 {
            self.speed_z = -self.speed_z;
        }
        self.turn += 0.02;
    }
}

struct Maze {
    cells: Vec<u8>,
}

impl Maze {
    fn new() -> Maze {
        Maze { cells: HALF.iter().flat_map(|half| half.bytes().chain(half[..9].bytes().rev())).collect() }
    }
    fn cell(&self, column: i64, row: i64) -> u8 {
        if row < 0 || row >= ROWS { b'#' } else { self.cells[(row * COLUMNS + column.rem_euclid(COLUMNS)) as usize] }
    }
    fn open(&self, column: i64, row: i64, den: bool) -> bool {
        let cell = self.cell(column, row);
        cell != b'#' && (den || (cell != b'-' && cell != b'='))
    }
    fn distances(&self, column: i64, row: i64, den: bool) -> Vec<i64> {
        let mut steps = vec![FAR; (COLUMNS * ROWS) as usize];
        steps[(row * COLUMNS + column) as usize] = 0;
        let mut queue = vec![row * COLUMNS + column];
        let mut index = 0;
        while index < queue.len() {
            let here = queue[index];
            index += 1;
            for way in 0..4 {
                let x = (here % COLUMNS + DX[way]).rem_euclid(COLUMNS);
                let y = here / COLUMNS + DY[way];
                if !self.open(x, y, den) || steps[(y * COLUMNS + x) as usize] != FAR {
                    continue;
                }
                steps[(y * COLUMNS + x) as usize] = steps[here as usize] + 1;
                queue.push(y * COLUMNS + x);
            }
        }
        steps
    }
}

fn measure(name: &str, mut frame: impl FnMut(i64) -> i64) {
    let (mut total, mut worst, mut sum) = (0.0, 0.0f64, 7);
    for number in 0..WARM + FRAMES {
        let start = Instant::now();
        sum = (sum * 31 + frame(number)) & 0xFFFFFF;
        let took = start.elapsed().as_secs_f64() * 1000.0;
        if number >= WARM {
            total += took;
            worst = worst.max(took);
        }
    }
    println!("{name} {} {worst} {sum}", total / FRAMES as f64);
}

fn main() {
    let mut models: Vec<Box<Model>> = (0..MODELS).map(Model::new).collect();
    let mut screen = Screen { list: Vec::new() };
    measure("models", |_| {
        screen.start();
        screen.clear(0x101830);
        for model in models.iter_mut() {
            model.step();
            screen.mesh(0, (model.x, model.y, model.z), (model.turn, model.turn, 0.0), 1.0);
        }
        screen.checksum()
    });

    let maze = Maze::new();
    let places: Vec<i64> = (0..COLUMNS * ROWS).filter(|i| maze.open(i % COLUMNS, i / COLUMNS, false)).collect();
    measure("paths", |number| {
        let mut sum = 0;
        for search in 0..SEARCHES {
            let place = places[((number * SEARCHES + search) % places.len() as i64) as usize];
            for steps in maze.distances(place % COLUMNS, place / COLUMNS, false) {
                sum = (sum * 31 + steps) & 0xFFFFFF;
            }
        }
        sum
    });
}
