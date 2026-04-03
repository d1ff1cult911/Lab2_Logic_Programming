:- consult('schedule.pl').

run_queries :-
    when(g1, math, D, T),
    write(D-T), nl,

    free_room(R, wed, 2),
    write(R), nl,

    group_load(g1, C),
    write(C), nl,

    gaps(g1, G),
    write(G), nl,

    overloaded_teacher(T),
    write(T), nl,

    generate_schedule(S),
    write(S), nl.