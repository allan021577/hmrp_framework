-- Job definitions. Grades are keyed by number starting at 0.
-- type: free-form tag your scripts can use (e.g. 'leo', 'ems')
-- isBoss: can manage the society account at a bank
Jobs = {
    unemployed = {
        label = 'Civilian',
        type = 'none',
        defaultDuty = true,
        grades = {
            [0] = { label = 'Freelancer', salary = 50 },
        },
    },
    police = {
        label = 'Los Santos Police',
        type = 'leo',
        defaultDuty = false,
        grades = {
            [0] = { label = 'Cadet',      salary = 150 },
            [1] = { label = 'Officer',    salary = 225 },
            [2] = { label = 'Sergeant',   salary = 300 },
            [3] = { label = 'Lieutenant', salary = 375 },
            [4] = { label = 'Chief',      salary = 450, isBoss = true },
        },
    },
    ambulance = {
        label = 'EMS',
        type = 'ems',
        defaultDuty = false,
        grades = {
            [0] = { label = 'Trainee',   salary = 150 },
            [1] = { label = 'Paramedic', salary = 225 },
            [2] = { label = 'Doctor',    salary = 300 },
            [3] = { label = 'Chief',     salary = 400, isBoss = true },
        },
    },
    mechanic = {
        label = 'Mechanic',
        type = 'mechanic',
        defaultDuty = true,
        grades = {
            [0] = { label = 'Apprentice',      salary = 100 },
            [1] = { label = 'Mechanic',        salary = 175 },
            [2] = { label = 'Senior Mechanic', salary = 225 },
            [3] = { label = 'Owner',           salary = 300, isBoss = true },
        },
    },
    taxi = {
        label = 'Downtown Cab Co.',
        type = 'none',
        defaultDuty = true,
        grades = {
            [0] = { label = 'Driver',  salary = 100 },
            [1] = { label = 'Manager', salary = 175, isBoss = true },
        },
    },
}
