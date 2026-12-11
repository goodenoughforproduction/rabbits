when the user clicks on New task
    he will navigate to page where we will only ask two things first task title and task description
        task description is optional
        there is a button at the bottom named "select frequency"
            is it only enabled when user gives task a title
            this button navigates the user to the task class selection page

    once the task class selection we will present the user with a button stack view listing a title and a brief description
        once: needs to be done once at a given date (and possibly given hour)
            clicking this button will navigate to a page where you select   
                the day to be done
                optionally pick an hour
                    optionally enable a reminder
        hourly: needs to be done every single day every N hours
            clicking this button will navigate to a page where you select
                start and end period in hours
                    example: start 10 AM ends 5 PM
                or use the previously settings value named "Taskable Hours" which sets the hours limits where task can be accomplished
                optionally enable a reminder for each hour
        daily: needs to be done every single day
            optionally enable a reminder for each hour
        weekly: needs to be done at least once a week
            clicking this button will navigate to a page where you select
                week daily: needs to be done every single day except the weekend days
                    clicking this button will navigate to a page where you select
                        optionally pick an hour to be applied to all days
                            optionally enable a reminder
                weekend daily: needs to be done every single day except the week days
                        optionally pick an hour to be applied to all days
                            optionally enable a reminder
                custom: you pick the week days this has to be done
                        optionally pick an hour to be applied to all or each days
                            optionally enable a reminder
        monthly: needs to be done once a month
            clicking this button will navigate to a page where you select
                the day to be done
                optionally pick an hour
                    optionally enable a reminder
                optionally enable a date shift for holiday & weekend
                    this option allow app to shift the date to before or after a holiday or weekend day
                        this is helpful for recurring "paying bills" tasks
        monthly Nth Days: needs to be done every Nth days of the month
            clicking this button will navigate to a page where you select
                the days to be done
                optionally pick an hour
                    optionally enable a reminder
                optionally enable a date shift for holiday & weekend
                    this option allow app to shift the date to before or after a holiday or weekend day
                        this is helpful for recurring "paying bills" tasks
        annually: needs to be done once a year
            clicking this button will navigate to a page where you select
                the day to be done
                optionally pick an hour
                    optionally enable a reminder
                optionally enable a date shift for holiday & weekend
                    this option allow app to shift the date to before or after a holiday or weekend day
                        this is helpful for recurring "paying bills" tasks
