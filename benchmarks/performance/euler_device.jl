using CUDA, MetricSpaces, Printf, Random, Statistics
CUDA.functional() || error("A functional CUDA device is required")
rng = Xoshiro(4661)
thresholds = 0:255
println("shape,mask,backend,julia_threads,median_ms,q1_ms,q3_ms")
for (rows, cols) in ((96, 96), (128, 128), (192, 192), (256, 256), (384, 384),
        (512, 512), (768, 768), (1024, 1024), (1536, 1536), (128, 1024)),
        mask_kind in (:byte, :bit)
    pixels = rand(rng, UInt8, rows, cols)
    byte_mask = Array(rand(rng, rows, cols) .> 0.12)
    mask = mask_kind === :bit ? BitMatrix(byte_mask) : byte_mask
    reference = cubical_ecc(pixels; mask, thresholds, device=:cpu).values
    for device in (:cpu, :gpu, :auto)
        run() = cubical_ecc(pixels; mask, thresholds, device)
        for _ in 1:5
            @assert run().values == reference
        end
        samples = Float64[]
        for _ in 1:31
            start = time_ns()
            result = run()
            push!(samples, (time_ns() - start) / 1e6)
            @assert result.values == reference
        end
        @printf("%dx%d,%s,%s,%d,%.6f,%.6f,%.6f\n", rows, cols, mask_kind, device,
            Threads.nthreads(), median(samples), quantile(samples, .25), quantile(samples, .75))
    end
end
