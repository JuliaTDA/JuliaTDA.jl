// Run the upstream engine once per process. Fixture I/O is outside the timer.
#define main ripser_cli_main
#include "ripser.cpp"
#undef main

#include <limits>

int main(int argc, char** argv) {
    if (argc != 5) {
        std::cerr << "usage: ripser-native MATRIX_F32 SIZE DIM THRESHOLD\n";
        return 2;
    }
    const auto n = std::stoul(argv[2]);
    const auto dim = std::stol(argv[3]);
    const auto threshold = std::stof(argv[4]);
    if (n < 2 || dim < 0) return 2;

    std::vector<value_t> matrix(n * n);
    std::ifstream input(argv[1], std::ios::binary);
    if (!input.read(reinterpret_cast<char*>(matrix.data()), matrix.size() * sizeof(value_t))) {
        std::cerr << "could not read Float32 matrix\n";
        return 2;
    }
    std::cout.precision(std::numeric_limits<value_t>::max_digits10);

    const auto start = std::chrono::steady_clock::now();
    std::vector<value_t> lower_triangle;
    lower_triangle.reserve(n * (n - 1) / 2);
    for (size_t row = 1; row < n; ++row) {
        const auto first = matrix.begin() + row * n;
        lower_triangle.insert(lower_triangle.end(), first, first + row);
    }
    auto distances = compressed_lower_distance_matrix(std::move(lower_triangle));
    ripser<sparse_distance_matrix>(sparse_distance_matrix(distances, threshold),
                                   dim, threshold, 1, 2).compute_barcodes();
    const std::chrono::duration<double> elapsed = std::chrono::steady_clock::now() - start;
    std::cout << "elapsed\t" << elapsed.count() << '\n';
}
