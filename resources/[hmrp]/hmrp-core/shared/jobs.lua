-- Job definitions. Grades are keyed by number starting at 0.
-- type: free-form tag your scripts can use (e.g. 'leo', 'ems')
-- isBoss: boss of the job (staff management in job scripts)
-- bankAuth: a boss can use the job's society bank account (default: true for bosses; set false to block)
-- offDutyPay: job-level; true pays paychecks while off duty even when Config.Paycheck.requireDuty is on
Jobs = {
    unemployed = {
        label = 'Civilian',
        type = 'none',
        defaultDuty = true,
        grades = {
            [0] = { label = 'Freelancer', salary = 50 },
        },
    },
    sasp = {
        label = 'San Andreas State Police',
        type = 'leo',
        defaultDuty = true,
        offDutyPay = false,     -- no paycheck while off duty
        grades = {
            [0]  = { label = 'Cadet',              salary = 400 },
            [1]  = { label = 'Trooper I',          salary = 500 },
            [2]  = { label = 'Trooper II',         salary = 550 },
            [3]  = { label = 'Trooper III',        salary = 600 },
            [4]  = { label = 'Senior Trooper',     salary = 650 },
            [5]  = { label = 'Master Trooper',     salary = 700 },
            [6]  = { label = 'Corporal',           salary = 800 },
            [7]  = { label = 'Sergeant',           salary = 900 },
            [8]  = { label = 'Staff Sergeant',     salary = 1000 },
            [9]  = { label = 'First Sergeant',     salary = 1100 },
            [10] = { label = 'Lieutenant',         salary = 1200 },
            [11] = { label = 'Captain',            salary = 1300 },
            [12] = { label = 'Major',              salary = 1400 },
            [13] = { label = 'Lieutenant Colonel', salary = 1500, isBoss = true, bankAuth = false },
            [14] = { label = 'Colonel',            salary = 1650, isBoss = true, bankAuth = true },
            [15] = { label = 'Commissioner',       salary = 1800, isBoss = true, bankAuth = true },
        },
    },
    sams = {
        label = 'EMS',
        type = 'ems',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            [0] = { label = 'Recruit',   salary = 700 },
            [1] = { label = 'Paramedic', salary = 1000 },
            [2] = { label = 'Doctor',    salary = 1200 },
            [3] = { label = 'Surgeon',   salary = 1600 },
            [4] = { label = 'Chief',     salary = 1900, isBoss = true, bankAuth = true },
        },
    },
    -- Owns Benny's and LS Customs Burton in hmrp-mechanic (shop `job` in its config)
    cruisincraftsman = {
        label = 'Cruisin Craftsman',
        type = 'mechanic',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            [0] = { label = 'Technician',    salary = 300 },
            [1] = { label = 'Mechanic',      salary = 500 },
            [2] = { label = 'Lead Mechanic', salary = 700 },
            [3] = { label = 'Manager',       salary = 850, isBoss = true, bankAuth = false },
            [4] = { label = 'Owner',         salary = 950, isBoss = true, bankAuth = true },
        },
    },
    -- Owns the Sandy Shores Motors shop in hmrp-mechanic
    sandyshoresmotors = {
        label = 'Sandy Shores Motors',
        type = 'mechanic',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            [0] = { label = 'Technician',    salary = 400 },
            [1] = { label = 'Mechanic',      salary = 700 },
            [2] = { label = 'Lead Mechanic', salary = 1000 },
            [3] = { label = 'Manager',       salary = 1100, isBoss = true, bankAuth = false },
            [4] = { label = 'Owner',         salary = 1200, isBoss = true, bankAuth = true },
        },
    },
    doj = {
        label = 'DOJ',
        type = 'doj',
        defaultDuty = true,
        offDutyPay = false,
        grades = {
            [0] = { label = 'Lawyer',     salary = 800 },
            [1] = { label = 'IRS',        salary = 1300 },
            [2] = { label = 'Prosecutor', salary = 1800 },
            [3] = { label = 'Judge',      salary = 2400, isBoss = true, bankAuth = true },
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
