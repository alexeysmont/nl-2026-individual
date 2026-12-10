using Statistics: mean

struct Participant
    name::String
    score::Float64
end

function read_results(path)
    participants = Participant[]

    open(path, "r") do file
        for (line_number, line) in enumerate(eachline(file))
            if isempty(strip(line))
                continue
            end

            fields = split(line, '\t'; keepempty=true)
            if length(fields) != 2
                error("строка $line_number: нужны имя и результат, разделённые табуляцией")
            end

            name = strip(fields[1])
            if isempty(name)
                error("строка $line_number: имя участника пустое")
            end

            score_text = strip(fields[2])
            score = tryparse(Float64, score_text)
            if score === nothing || !isfinite(score)
                error("строка $line_number: результат должен быть конечным числом")
            end

            push!(participants, Participant(name, score))
        end
    end

    if isempty(participants)
        error("в файле нет результатов")
    end

    return participants
end

function save_ranking(path, participants)
    open(path, "w") do file
        println(file, "имя\tрезультат")
        for participant in participants
            println(file, participant.name, '\t', participant.score)
        end
    end
end

function main()
    participants = read_results("results.tsv")
    sort!(participants; by=participant -> participant.score, rev=true)

    best_score = participants[1].score
    scores = [participant.score for participant in participants]
    average_score = round(mean(scores); digits=2)

    output_path = "ranking.tsv"
    save_ranking(output_path, participants)

    println("лучший результат: ", best_score)
    for participant in participants
        if participant.score == best_score
            println("победитель: ", participant.name)
        end
    end
    println("средний результат: ", average_score)
    println("рейтинг сохранён в ", output_path)
end

try
    main()
catch exception
    print(stderr, "ошибка: ")
    showerror(stderr, exception)
    println(stderr)
    exit(1)
end
