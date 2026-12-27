package main

import (
	"fmt"
	"math"
	"strings"
	"time"
)

const (
	frames, warm, modelCount, searches = 300, 60, 1000, 20
	columns, rows, far                 = 19, 21, 9999
)

var dx, dy = [4]int{0, -1, 0, 1}, [4]int{-1, 0, 1, 0}

var half = []string{"##########", "#o.......#", "#.##.###.#", "#.........", "#.##.#.###", "#....#...#", "####.###.#",
	"####.#....", "####.#.##-", "    ...#==", "####.#.###", "####.#....", "####.#.###", "#........#", "#.##.###.#",
	"#o.#......", "##.#.#.###", "#....#...#", "#.######.#", "#.........", "##########"}

type screen struct{ list []int }

func whole(number float64) int { return int(math.Round(number * 1000)) }

func (s *screen) start()          { s.list = s.list[:0] }
func (s *screen) add(number int)  { s.list = append(s.list, number) }
func (s *screen) clear(color int) { s.add(1); s.add(color) }
func (s *screen) place(x, y, z float64) {
	s.add(whole(x))
	s.add(whole(y))
	s.add(whole(z))
}
func (s *screen) mesh(mesh int, x, y, z, turnX, turnY, turnZ, scale float64) {
	s.add(5)
	s.add(mesh)
	s.place(x, y, z)
	s.place(turnX, turnY, turnZ)
	s.add(whole(scale))
}
func (s *screen) checksum() int {
	sum := 7
	for _, number := range s.list {
		sum = (sum*31 + number) & 0xFFFFFF
	}
	return sum
}

type model struct{ x, y, z, speedX, speedZ, turn float64 }

func newModel(index int) *model {
	return &model{float64(index%32) - 16, float64(index / 32 % 4), float64(index/128*2) - 8,
		float64(index*7%13-6) * 0.01, float64(index*5%11-5) * 0.01, float64(index) * 0.1}
}

func (m *model) step() {
	m.x += m.speedX
	m.z += m.speedZ
	if m.x < -16 || m.x > 16 {
		m.speedX = -m.speedX
	}
	if m.z < -16 || m.z > 16 {
		m.speedZ = -m.speedZ
	}
	m.turn += 0.02
}

type maze struct{ cells string }

func newMaze() *maze {
	var cells strings.Builder
	for _, row := range half {
		cells.WriteString(row)
		for i := 8; i >= 0; i-- {
			cells.WriteByte(row[i])
		}
	}
	return &maze{cells.String()}
}

func wrap(column int) int { return (column + columns) % columns }

func (m *maze) cell(column, row int) byte {
	if row < 0 || row >= rows {
		return '#'
	}
	return m.cells[row*columns+wrap(column)]
}

func (m *maze) open(column, row int, den bool) bool {
	cell := m.cell(column, row)
	return cell != '#' && (den || (cell != '-' && cell != '='))
}

func (m *maze) distances(column, row int, den bool) []int {
	steps := make([]int, columns*rows)
	for i := range steps {
		steps[i] = far
	}
	steps[row*columns+column] = 0
	queue := []int{row*columns + column}
	for index := 0; index < len(queue); index++ {
		here := queue[index]
		for way := 0; way < 4; way++ {
			x, y := wrap(here%columns+dx[way]), here/columns+dy[way]
			if !m.open(x, y, den) || steps[y*columns+x] != far {
				continue
			}
			steps[y*columns+x] = steps[here] + 1
			queue = append(queue, y*columns+x)
		}
	}
	return steps
}

func measure(name string, frame func(int) int) {
	total, worst, sum := 0.0, 0.0, 7
	for number := 0; number < warm+frames; number++ {
		start := time.Now()
		sum = (sum*31 + frame(number)) & 0xFFFFFF
		took := float64(time.Since(start).Nanoseconds()) / 1e6
		if number >= warm {
			total += took
			worst = math.Max(worst, took)
		}
	}
	fmt.Println(name, total/frames, worst, sum)
}

func main() {
	models := make([]*model, modelCount)
	for i := range models {
		models[i] = newModel(i)
	}
	picture := &screen{}
	measure("models", func(int) int {
		picture.start()
		picture.clear(0x101830)
		for _, m := range models {
			m.step()
			picture.mesh(0, m.x, m.y, m.z, m.turn, m.turn, 0, 1)
		}
		return picture.checksum()
	})

	forest := newMaze()
	places := []int{}
	for i := 0; i < columns*rows; i++ {
		if forest.open(i%columns, i/columns, false) {
			places = append(places, i)
		}
	}
	measure("paths", func(number int) int {
		sum := 0
		for search := 0; search < searches; search++ {
			place := places[(number*searches+search)%len(places)]
			for _, steps := range forest.distances(place%columns, place/columns, false) {
				sum = (sum*31 + steps) & 0xFFFFFF
			}
		}
		return sum
	})
}
