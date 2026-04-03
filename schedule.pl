:- use_module(library(clpfd)).

% =====================================================
% ДАННЫЕ
% =====================================================

group(g1). group(g2). group(g3). group(g4). group(g5).

teacher(t1). teacher(t2). teacher(t3). teacher(t4). teacher(t5).

subject(math). subject(physics). subject(cs).
subject(ai). subject(db). subject(ml).
subject(se). subject(net). subject(stat). subject(philosophy).

room(r1). room(r2). room(r3). room(r4). room(r5).
room(r6). room(r7). room(r8). room(r9). room(r10).

day(mon). day(tue). day(wed). day(thu). day(fri).

time(1). time(2). time(3). time(4). time(5). time(6).

% =====================================================
% РАСПИСАНИЕ (пример)
% =====================================================

lesson(g1, math, t1, mon, 1, r1).
lesson(g1, physics, t2, mon, 2, r2).
lesson(g1, cs, t3, tue, 1, r3).

lesson(g2, math, t1, mon, 1, r4).
lesson(g2, ai, t4, tue, 2, r5).

lesson(g3, db, t5, wed, 3, r6).
lesson(g4, ml, t4, thu, 4, r7).
lesson(g5, net, t3, fri, 5, r8).

% =====================================================
% УРОВЕНЬ 1 — БАЗОВЫЕ ЗАПРОСЫ
% =====================================================

% когда у группы предмет
when(Group, Subject, Day, Time) :-
    lesson(Group, Subject, _, Day, Time, _).

% свободная аудитория
free_room(Room, Day, Time) :-
    room(Room),
    \+ lesson(_, _, _, Day, Time, Room).

% нагрузка группы
group_load(Group, Count) :-
    findall(1, lesson(Group,_,_,_,_,_), L),
    length(L, Count).

% занятия преподавателя
teacher_schedule(Teacher, Group, Subject, Day, Time) :-
    lesson(Group, Subject, Teacher, Day, Time, _).

% свободные дни преподавателя
free_day_teacher(T, D) :-
    day(D),
    \+ lesson(_,_,T,D,_,_).

% =====================================================
% УРОВЕНЬ 2 — АНАЛИТИКА И ПРОВЕРКИ
% =====================================================

% конфликты групп
no_group_conflicts :-
    \+ (
        lesson(G,_,_,D,T,_),
        lesson(G,_,_,D,T,_),
        fail
    ).

% конфликты преподавателей
no_teacher_conflicts :-
    \+ (
        lesson(_,_,T,D,Time,_),
        lesson(_,_,T,D,Time,_),
        fail
    ).

% конфликты аудиторий
no_room_conflicts :-
    \+ (
        lesson(_,_,_,D,T,R),
        lesson(_,_,_,D,T,R),
        fail
    ).

% окна (перерывы)
gaps(Group, Count) :-
    findall(Time, lesson(Group,_,_,_,Time,_), Times),
    sort(Times, Sorted),
    count_gaps(Sorted, Count).

count_gaps([], 0).
count_gaps([_], 0).
count_gaps([A,B|T], Count) :-
    Gap is B - A - 1,
    count_gaps([B|T], C1),
    Count is C1 + max(Gap,0).

% минимальный день
min_day(Group, Day) :-
    findall(D, lesson(Group,_,_,D,_,_), Days),
    sort(Days, [Day|_]).

% перегруженные преподаватели (>3 занятий)
overloaded_teacher(T) :-
    findall(1, lesson(_,_,T,_,_,_), L),
    length(L, Count),
    Count > 3.

% можно переставить пары
can_swap(G1, G2) :-
    lesson(G1,S1,T1,D1,Time1,R1),
    lesson(G2,S2,T2,D2,Time2,R2),
    G1 \= G2,
    \+ lesson(_,_,_,D1,Time1,R2),
    \+ lesson(_,_,_,D2,Time2,R1).

% =====================================================
% УРОВЕНЬ 3 — CLP ГЕНЕРАЦИЯ
% =====================================================

% слот 1..30 (5 дней × 6 пар)
slot(S) :- S in 1..30.

% генерация расписания
generate_schedule(Slots) :-
    length(Slots, 10),
    Slots ins 1..30,

    % нет пересечений
    all_different(Slots),

    % ограничение: не более 2 занятий в день
    constrain_days(Slots),

    labeling([ff], Slots).

% ограничение по дням
constrain_days([]).
constrain_days([S|T]) :-
    Day #= (S-1) // 6,
    count_same_day(Day, [S|T], Count),
    Count #=< 2,
    constrain_days(T).

count_same_day(_, [], 0).
count_same_day(Day, [S|T], Count) :-
    DayS #= (S-1) // 6,
    (Day #= DayS) #<==> B,
    count_same_day(Day, T, C1),
    Count #= C1 + B.

% =====================================================
% ДОПОЛНИТЕЛЬНО — ПУТИ И АНАЛИЗ
% =====================================================

% связи
related(G1,G2) :-
    lesson(G1,_,T,_,_,_),
    lesson(G2,_,T,_,_,_),
    G1 \= G2.

% =====================================================
% ЭКСПОРТ
% =====================================================

export_csv(File) :-
    open(File, write, S),
    forall(lesson(G,Sbj,T,D,Time,R),
        format(S, "~w,~w,~w,~w,~w,~w~n",
        [G,Sbj,T,D,Time,R])),
    close(S).

% HTML экспорт
export_html(File) :-
    open(File, write, S),
    write(S, "<html><body><table border='1'>"),
    forall(lesson(G,Sbj,T,D,Time,R),
        format(S,
        "<tr><td>~w</td><td>~w</td><td>~w</td><td>~w</td><td>~w</td><td>~w</td></tr>",
        [G,Sbj,T,D,Time,R])),
    write(S, "</table></body></html>"),
    close(S).

% =====================================================
% УТИЛИТЫ
% =====================================================

% сколько занятий в день
lessons_per_day(Group, Day, Count) :-
    findall(1, lesson(Group,_,_,Day,_,_), L),
    length(L, Count).