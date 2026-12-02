# logo.svg
# A magnetosphere in the Julia colors, Sun to the left: planet, a compressed dayside
# field line, two stretched tail field lines, and the magnetopause.
# One mark serves every size: ribbons taper to their ends, so the mark stays light at
# full size while the mid-ribbon widths are what must survive at 16 px.

const BLUE, GREEN, PURPLE, RED = "#4063D8", "#389826", "#9558B2", "#CB3C33"

const SIZE = 512
const CENTER = (194.0, 256.0)   # planet centre; offset sunward so the whole mark is centred
const PLANET_RADIUS = 54.0
const TIP = 8.0                 # outline stroke on every ribbon; rounds the pointed ends

place(x, y) = (CENTER[1] + x, CENTER[2] - y)   # x tailward, y north, relative to the planet

"Dipole-like dayside field line, with apex `a` sunward of the planet and footpoints at latitude ±`λmax`."
dayside(a, b, λmax; n = 16) = [place(-a * cos(λ)^3, b * cos(λ)^2 * sin(λ)) for λ in range(-λmax, λmax; length = n + 1)]

"Tail field line from the cusp, stretched antisunward; `north` = ±1 picks the hemisphere. Hand-placed."
tail(north) = [place(x, north * y) for (x, y) in ((22, 70), (58, 100), (120, 115), (192, 104), (254, 80), (302, 52))]

"Magnetopause r = r₀ (2 / (1 + cos θ))^α (Shue et al. 1997 form), θ measured from the Sun direction."
function magnetopause(r0, α, θmax; n = 24)
    return map(range(-θmax, θmax; length = n + 1)) do θ
        r = r0 * (2 / (1 + cos(θ)))^α
        place(-r * cos(θ), r * sin(θ))
    end
end

fmt(p) = join(round.(p; digits = 1), " ")

"Append a Catmull-Rom spline through `pts` to `io`, as cubic Béziers continuing from `pts[1]`."
function spline!(io, pts)
    for i in 1:(length(pts) - 1)
        p0, p1, p2, p3 = pts[max(i - 1, 1)], pts[i], pts[i + 1], pts[min(i + 2, end)]
        print(io, "C", fmt(p1 .+ (p2 .- p0) ./ 6), " ", fmt(p2 .- (p3 .- p1) ./ 6), " ", fmt(p2))
    end
    return io
end

"SVG path data outlining a ribbon along `pts` whose width at normalised arc length t ∈ [0, 1] is `width(t)`."
function ribbon(pts, width)
    s = cumsum([0.0; [hypot((pts[i + 1] .- pts[i])...) for i in 1:(length(pts) - 1)]])
    edge(side) = map(eachindex(pts)) do i
        d = pts[min(i + 1, end)] .- pts[max(i - 1, 1)]
        pts[i] .+ (-d[2], d[1]) .* (side * width(s[i] / s[end]) / 2 / hypot(d...))
    end
    left, right = edge(1), reverse(edge(-1))
    io = IOBuffer()
    print(io, "M", fmt(left[1]))
    spline!(io, left)
    print(io, "L", fmt(right[1]))
    spline!(io, right)
    print(io, "Z")
    return String(take!(io))
end

# Width profile rising from 0 at both ends to `w`; `skew` < 1 moves the widest point toward the start
bulge(w; sharpness = 1.0, skew = 1.0) = t -> w * sin(π * t^skew)^sharpness

function logo()
    ribbons = [
        PURPLE => ribbon(magnetopause(154, 0.36, deg2rad(142)), bulge(26; sharpness = 0.8)),
        GREEN => ribbon(tail(+1), bulge(32; skew = 0.7)),
        GREEN => ribbon(tail(-1), bulge(32; skew = 0.7)),
        RED => ribbon(dayside(92, 150, deg2rad(38)), bulge(26)),
    ]
    paths = join(("""    <path fill="$c" stroke="$c" d="$d"/>\n""" for (c, d) in ribbons))
    return """
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $SIZE $SIZE">
      <g stroke-width="$(Int(TIP))" stroke-linejoin="round">
    $(paths)  </g>
      <circle cx="$(Int(CENTER[1]))" cy="$(Int(CENTER[2]))" r="$(Int(PLANET_RADIUS))" fill="$BLUE"/>
    </svg>
    """
end

write(joinpath(@__DIR__, "logo.svg"), logo())
