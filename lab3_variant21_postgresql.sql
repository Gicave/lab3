-- Лабораторная работа №3. Межтабличные связи (PostgreSQL)
-- Вариант 21. Почтовые отделения и графики работы.
-- Запустить целиком в pgAdmin (Query Tool) в существующей базе данных.
-- Скрипт создает отдельную схему lab3_v21. Данные ЛР №2 не изменяются.
-- Повторный запуск: используйте новую пустую схему или другую базу данных.

BEGIN;

-- Подготовка таблиц по структуре варианта 21 из ЛР №1 и №2.
CREATE SCHEMA lab3_v21;

-- Главная таблица: почтовые отделения.
CREATE TABLE lab3_v21.post_offices (
    post_office_id INTEGER PRIMARY KEY,
    address TEXT NOT NULL,
    city TEXT NOT NULL,
    district TEXT,
    postal_index TEXT NOT NULL,
    phone TEXT
);

-- Зависимая таблица: графики работы отделов.
CREATE TABLE lab3_v21.work_schedules (
    post_office_id INTEGER NOT NULL,
    department_id INTEGER NOT NULL,
    weekday INTEGER NOT NULL CHECK (weekday BETWEEN 1 AND 7),
    work_start TIME NOT NULL,
    work_end TIME NOT NULL,
    break_start TIME,
    break_end TIME,
    PRIMARY KEY (post_office_id, department_id, weekday),
    CHECK (work_end > work_start),
    CHECK ((break_start IS NULL AND break_end IS NULL)
        OR (break_start IS NOT NULL AND break_end IS NOT NULL
            AND break_end > break_start)),
    -- Внешний ключ: график может ссылаться только на существующее отделение.
    CONSTRAINT fk_schedule_post_office
        FOREIGN KEY (post_office_id)
        REFERENCES lab3_v21.post_offices (post_office_id)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- Демонстрационные данные: отделения 101–106 из ЛР №2
-- и новое отделение 107, для которого график не определен.
INSERT INTO lab3_v21.post_offices VALUES
    (101, 'ул. Лесная, д. 1', 'Москва', 'Тверской', '150001', '+74950000001'),
    (102, 'ул. Садовая, д. 8', 'Москва', 'Пресненский', '150002', '+74950000002'),
    (103, 'ул. Тверская, д. 15', 'Москва', 'Тверской', '101000', '+74950000003'),
    (104, 'ул. Советская, д. 7', 'Ярославль', 'Ленинский', '150123', '+74852000004'),
    (105, 'ул. Новая, д. 12', 'Москва', 'Арбат', '1500001', '+74950000005'),
    (106, 'ул. Покровка, д. 20', 'Москва', 'Басманный', '150089', '+74950000006'),
    (107, 'ул. Полевая, д. 5', 'Москва', 'Сокольники', '107014', '+74950000007');

-- Дни недели: 1 — понедельник, 7 — воскресенье.
INSERT INTO lab3_v21.work_schedules VALUES
    (101, 1,  1, '09:00', '18:00', '14:00', '15:00'),
    (101, 1,  6, '09:00', '17:00', '14:00', '14:30'),
    (101, 2,  2, '08:00', '17:00', '12:30', '13:00'),
    (101, 2,  4, '08:00', '17:00', '12:30', '13:00'),
    (102, 3,  5, '11:00', '19:00', NULL, NULL),
    (102, 4,  6, '08:00', '17:00', '11:00', '11:30'),
    (103, 5,  2, '09:00', '17:00', '13:00', '13:30'),
    (103, 5,  4, '09:00', '17:00', '13:00', '13:30'),
    (104, 6,  6, '09:00', '17:00', '14:00', '14:30'),
    (105, 7,  7, '09:00', '17:00', '14:00', '15:00'),
    (106, 8,  1, '08:00', '17:00', '12:00', '12:30'),
    (106, 8,  2, '08:00', '17:00', '12:00', '12:30'),
    (106, 9,  2, '08:00', '17:00', '12:30', '13:00'),
    (106, 9,  4, '08:00', '17:00', '12:30', '13:00'),
    (106, 10, 7, '09:00', '17:00', '10:00', '11:00');


-- ЗАДАНИЕ 1. Проверить обеспечение ссылочной целостности.
-- Запрос выводит внешний ключ зависимой таблицы.
SELECT conname AS constraint_name,
       pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE conrelid = 'lab3_v21.work_schedules'::regclass
  AND contype = 'f';


-- ЗАДАНИЕ 2. Нарушить ссылочную целостность.
-- Временно удаляем внешний ключ, чтобы можно было добавить ошибочную запись.
ALTER TABLE lab3_v21.work_schedules
DROP CONSTRAINT fk_schedule_post_office;

-- Отделения 999 нет в таблице post_offices.
-- Без внешнего ключа PostgreSQL разрешает добавить этот график.
INSERT INTO lab3_v21.work_schedules VALUES
    (999, 11, 1, '09:00', '18:00', '13:00', '14:00');


-- ЗАДАНИЕ 3. Левостороннее соединение (LEFT JOIN).
-- Выводит все отделения, даже если у них отсутствует график.
-- У отделения 107 столбцы графика будут содержать NULL.
SELECT p.*, s.department_id, s.weekday,
       s.work_start, s.work_end, s.break_start, s.break_end
FROM lab3_v21.post_offices AS p
LEFT JOIN lab3_v21.work_schedules AS s
    ON p.post_office_id = s.post_office_id
ORDER BY p.post_office_id, s.department_id, s.weekday;


-- ЗАДАНИЕ 4. Правостороннее соединение (RIGHT JOIN).
-- Выводит все графики, даже если отделение не зарегистрировано.
-- У графика с кодом отделения 999 столбцы p.* будут содержать NULL.
SELECT p.*, s.post_office_id AS schedule_office_id,
       s.department_id, s.weekday,
       s.work_start, s.work_end, s.break_start, s.break_end
FROM lab3_v21.post_offices AS p
RIGHT JOIN lab3_v21.work_schedules AS s
    ON p.post_office_id = s.post_office_id
ORDER BY s.post_office_id, s.department_id, s.weekday;


-- Дополнительно: симметричное соединение (FULL OUTER JOIN).
-- Выводит обе ситуации одновременно: отделение 107 без графика
-- и график отделения 999, которого нет в главной таблице.
SELECT p.*, s.post_office_id AS schedule_office_id,
       s.department_id, s.weekday,
       s.work_start, s.work_end, s.break_start, s.break_end
FROM lab3_v21.post_offices AS p
FULL OUTER JOIN lab3_v21.work_schedules AS s
    ON p.post_office_id = s.post_office_id
ORDER BY COALESCE(p.post_office_id, s.post_office_id),
         s.department_id, s.weekday;


-- ЗАДАНИЕ 5. Найти нарушение ссылочной целостности.
-- Оставляем только графики, для которых отсутствует родительская запись.
-- До исправления запрос должен вывести одну запись (999, 11, 1).
SELECT s.*
FROM lab3_v21.post_offices AS p
RIGHT JOIN lab3_v21.work_schedules AS s
    ON p.post_office_id = s.post_office_id
WHERE p.post_office_id IS NULL;

-- Отделения без графика. Это НЕ нарушение внешнего ключа.
-- Код 107 есть в главной таблице, а зависимых записей для него нет.
SELECT p.*
FROM lab3_v21.post_offices AS p
LEFT JOIN lab3_v21.work_schedules AS s
    ON p.post_office_id = s.post_office_id
WHERE s.post_office_id IS NULL;


-- Восстановление ссылочной целостности.
-- Удаляем только специально добавленную ошибочную запись.
DELETE FROM lab3_v21.work_schedules
WHERE post_office_id = 999 AND department_id = 11 AND weekday = 1;

-- Возвращаем внешний ключ с каскадным обновлением и удалением.
ALTER TABLE lab3_v21.work_schedules
ADD CONSTRAINT fk_schedule_post_office
    FOREIGN KEY (post_office_id)
    REFERENCES lab3_v21.post_offices (post_office_id)
    ON UPDATE CASCADE ON DELETE CASCADE;

-- Итоговая проверка: результат должен быть пустым.
SELECT s.*
FROM lab3_v21.post_offices AS p
RIGHT JOIN lab3_v21.work_schedules AS s
    ON p.post_office_id = s.post_office_id
WHERE p.post_office_id IS NULL;

-- Проверка: ограничение снова существует и валидировано (true).
SELECT conname AS constraint_name, convalidated AS is_valid
FROM pg_constraint
WHERE conrelid = 'lab3_v21.work_schedules'::regclass
  AND contype = 'f';

COMMIT;

-- Вывод:
-- LEFT JOIN сохраняет все записи левой таблицы.
-- RIGHT JOIN сохраняет все записи правой таблицы.
-- FULL OUTER JOIN сохраняет записи обеих таблиц.
-- NULL в первичном ключе главной таблицы в результате RIGHT JOIN
-- указывает на отсутствующее отделение. После удаления ошибочного
-- графика и восстановления внешнего ключа целостность восстановлена.
-- Примечание: в варианте 21 отдельной таблицы отделов нет, поэтому
-- отсутствие графика демонстрируется на отделении без записей графика.
