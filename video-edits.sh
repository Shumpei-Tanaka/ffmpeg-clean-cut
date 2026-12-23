vt_time() {
    awk -F: '{
        if (NF == 1) print $1
        else if (NF == 2) print $1 * 60 + $2
        else if (NF == 3) print $1 * 3600 + $2 * 60 + $3
        else exit 1
    }'
}

vt_keyframe() {
    local input=$1 target=$2 mode=$3

    ffprobe -v error \
        -select_streams v:0 \
        -skip_frame nokey \
        -show_frames \
        -show_entries frame=best_effort_timestamp_time \
        -of default=noprint_wrappers=1:nokey=1 \
        "$input" |
    awk -v target="$target" -v mode="$mode" '
        $1 ~ /^-?[0-9]+([.][0-9]+)?$/ && $1 >= 0 {
            t = $1 + 0

            if (mode == "before" && t <= target && (!found || t > result)) {
                found = 1
                result = t
            }

            if (mode == "after" && t >= target && (!found || t < result)) {
                found = 1
                result = t
            }

            if (mode == "nearest") {
                d = t - target
                if (d < 0) d = -d
                if (!found || d < best) {
                    found = 1
                    best = d
                    result = t
                }
            }
        }
        END {
            if (found) printf "%.6f\n", result
            else exit 1
        }
    '
}

_vt() {
    local mode=$1 input=$2 start=$3 end=$4
    local output="${input%.*}_trim.${input##*.}"
    local tmp duration s e cut_start cut_end status

    [[ "$mode" == "after" ]] && mode_end=before
    [[ "$mode" == "before" ]] && mode_end=after

    [[ -f "$input" ]] || return 1

    duration=$(ffprobe -v error \
        -show_entries format=duration \
        -of default=noprint_wrappers=1:nokey=1 "$input") || return 1

    s=$(printf '%s\n' "$start" | vt_time) || return 1
    e=$(printf '%s\n' "$end" | vt_time) || return 1

    awk -v s="$s" -v e="$e" -v d="$duration" \
        'BEGIN { exit !(s >= 0 && e > s && e < d) }' || return 1

    cut_start=$(vt_keyframe "$input" "$s" "$mode") || return 1
    cut_end=$(vt_keyframe "$input" "$e" "$mode_end") || return 1

    awk -v a="$cut_start" -v b="$cut_end" \
        'BEGIN { exit !(b > a) }' || return 1

    echo "Cut boundaries: $cut_start - $cut_end"

    tmp=$(mktemp -d) || return 1

    ffmpeg -i "$input" -to "$cut_start" \
        -c copy -map_metadata 0 -movflags use_metadata_tags "$tmp/1.${input##*.}" &&
    ffmpeg -ss "$cut_end" -i "$input" \
        -c copy -map_metadata 0 -movflags use_metadata_tags "$tmp/2.${input##*.}" &&
    printf "file '%s'\nfile '%s'\n" \
        "$tmp/1.${input##*.}" "$tmp/2.${input##*.}" > "$tmp/list.txt" &&
    ffmpeg -f concat -safe 0 -i "$tmp/list.txt" \
        -i "$input" \
        -map 0 -map_metadata 1 \
        -c copy -movflags use_metadata_tags "$output"

    status=$?
    rm -rf "$tmp"
    return "$status"
}

vt() {
    _vt after "$@"
}

vtn() {
    _vt before "$@"
}

_vc() {
    local mode=$1 input=$2 start=$3 end=$4
    local mode_end=$mode
    local output="${input%.*}_cut.${input##*.}"
    local duration s e cut_start cut_end

    [[ "$mode" == "before" ]] && mode_end=after
    [[ "$mode" == "after" ]] && mode_end=before

    [[ -f "$input" ]] || return 1
    [[ "$end" == "0" ]] && end=""

    duration=$(ffprobe -v error \
        -show_entries format=duration \
        -of default=noprint_wrappers=1:nokey=1 "$input") || return 1

    s=$(printf '%s\n' "$start" | vt_time) || return 1

    if [[ -n "$end" ]]; then
        e=$(printf '%s\n' "$end" | vt_time) || return 1

        awk -v s="$s" -v e="$e" -v d="$duration" \
            'BEGIN { exit !(s >= 0 && e > s && e <= d) }' || return 1

        cut_start=$(vt_keyframe "$input" "$s" "$mode") || return 1
        cut_end=$(vt_keyframe "$input" "$e" "$mode_end") || return 1

        awk -v a="$cut_start" -v b="$cut_end" \
            'BEGIN { exit !(b > a) }' || return 1

        echo "Cut boundaries: $cut_start - $cut_end"

        ffmpeg -ss "$cut_start" -i "$input" \
            -t "$(awk -v a="$cut_start" -v b="$cut_end" 'BEGIN { print b-a }')" \
            -c copy -map_metadata 0 -movflags use_metadata_tags "$output"
    else
        awk -v s="$s" -v d="$duration" \
            'BEGIN { exit !(s >= 0 && s < d) }' || return 1

        cut_start=$(vt_keyframe "$input" "$s" "$mode") || return 1

        echo "Cut boundary: $cut_start"

        ffmpeg -ss "$cut_start" -i "$input" \
            -c copy -map_metadata 0 -movflags use_metadata_tags "$output"
    fi
}

vc() {
    _vc before "$@"
}

vcn() {
    _vc after "$@"
}
