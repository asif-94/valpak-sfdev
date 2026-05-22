import { LightningElement, track } from 'lwc';
import FORM_FACTOR from '@salesforce/client/formFactor';
import getDeadlines from '@salesforce/apex/DeadlineCalendarController.getDeadlines';

export default class DeadlineMonthCalendar extends LightningElement {
    @track currentYear;
    @track currentMonth; // 0-11
    @track currentMonthLabel;
    @track days = [];
    @track todayString;

    @track paramBlue = true;
    @track paramClipp = true;
    @track paramSolo = true;
    isMobile = false; // flag for mobile
    weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    // Type → background colors
    typeColors = {
        'Order Deadline': '#52c41a',
        'Art Deadline': '#fa8c16',
        'Mail Date': '#1890ff'
    };

    typeColorsArray = [
        { key: 'Order Deadline', color: '#52c41a', style: '' },
        { key: 'Art Deadline', color: '#fa8c16', style: '' },
        { key: 'Mail Date', color: '#1890ff', style: '' }
    ];

    // Priority → border colors
    priorityColors = [
        { key: 'High', color: '#ff4d4f' },
        { key: 'Medium', color: '#faad14' },
        { key: 'Low', color: '#d9d9d9' }
    ];

    connectedCallback() {
        const today = new Date();
        this.currentYear = today.getFullYear();
        this.currentMonth = today.getMonth(); // 0 = Jan
        this.todayString = this.formatDate(today);

        // ✅ Detect Mobile with Lightning formFactor
        this.isMobile = FORM_FACTOR === 'Small';

        // Add inline styles to legend
        this.typeColorsArray = this.typeColorsArray.map(item => {
            return { ...item, style: `background-color: ${item.color};` };
        });

        this.loadDeadlines();
    }

    // Utility: format YYYY-MM-DD
    formatDate(date) {
        const y = date.getFullYear();
        const m = String(date.getMonth() + 1).padStart(2, '0');
        const d = String(date.getDate()).padStart(2, '0');
        return `${y}-${m}-${d}`;
    }

    get currentMonthLabelText() {
        return new Date(this.currentYear, this.currentMonth)
            .toLocaleString('default', { month: 'long', year: 'numeric' });
    }

    async loadDeadlines() {
        const startDate = new Date(this.currentYear, this.currentMonth, 1);
        const endDate = new Date(this.currentYear, this.currentMonth + 1, 0);

        try {
            const deadlines = await getDeadlines({
                startDate: startDate.toISOString().split('T')[0],
                endDate: endDate.toISOString().split('T')[0],
                paramBlue: this.paramBlue,
                paramClipp: this.paramClipp,
                paramSolo: this.paramSolo
            });

            const deadlineMap = {};

            deadlines.forEach(d => {
                let record = { ...d };
                const dateObj = new Date(record.Deadline_DateTime);

                // Short name only on Mobile
                if (this.isMobile && record.Name) {
                    record.shortName = record.Name.substring(0, 10);
                    record.displayName = record.shortName;   // use short name on mobile
                } else {
                    record.displayName = record.Name;        // full name on desktop
                }

                // Format time as HH:MM AM/PM
                let hours = dateObj.getHours();
                const minutes = dateObj.getMinutes().toString().padStart(2, '0');
                const ampm = hours >= 12 ? 'PM' : 'AM';
                hours = hours % 12 || 12;
                record.timeString = `${hours}:${minutes} ${ampm}`;
                if ( record.Type == 'Mail Date'){
                    record.timeString ='';
                }
                record.fullDateTime = record.Deadline_DateTime;

                const dateKey = record.Deadline_DateTime.split('T')[0];
                const typeColor = this.typeColors[record.Type] || '#d9d9d9';
                const priorityObj =
                    this.priorityColors.find(p => p.key === record.Priority) || { color: '#000' };

                record.colorStyle = `
                    background-color: ${typeColor};
                    color: #fff;
                    padding: 2px 4px;
                    border-radius: 3px;
                    font-size: 0.65rem;
                    display: block;
                    margin-bottom: 1px;
                `;

                if (!deadlineMap[dateKey]) {
                    deadlineMap[dateKey] = [];
                }
                deadlineMap[dateKey].push(record);
            });

            // Sort deadlines per day
            Object.keys(deadlineMap).forEach(key => {
                deadlineMap[key].sort(
                    (a, b) => new Date(a.Deadline_DateTime) - new Date(b.Deadline_DateTime)
                );
            });

            this.generateMonth(this.currentYear, this.currentMonth, deadlineMap);
        } catch (error) {
            console.error('Error loading deadlines', error);
        }
    }

    generateMonth(year, month, deadlineMap) {
        this.days = [];
        const firstDayIndex = new Date(year, month, 1).getDay();
        const daysInMonth = new Date(year, month + 1, 0).getDate();

        // Leading blanks
        for (let e = 0; e < firstDayIndex; e++) {
            this.days.push({
                day: null,
                dateKey: `empty-${month}-${e}`,
                deadlines: [],
                className: 'day-cell empty'
            });
        }

        // Actual days
        for (let day = 1; day <= daysInMonth; day++) {
            const dateKey = new Date(year, month, day).toISOString().split('T')[0];
            const isToday = dateKey === this.todayString;
            this.days.push({
                day,
                dateKey,
                deadlines: deadlineMap[dateKey] || [],
                className: `day-cell ${isToday ? 'today-cell' : ''}`
            });
        }
    }

    // Navigation
    prevMonth() {
        if (this.currentMonth === 0) {
            this.currentMonth = 11;
            this.currentYear -= 1;
        } else {
            this.currentMonth -= 1;
        }
        this.loadDeadlines();
    }

    nextMonth() {
        if (this.currentMonth === 11) {
            this.currentMonth = 0;
            this.currentYear += 1;
        } else {
            this.currentMonth += 1;
        }
        this.loadDeadlines();
    }

    handleRefresh(event) {
        const checkboxName = event.target.name;
        const checked = event.target.checked;

        if (checkboxName === 'paramBlue') {
            this.paramBlue = checked;
        } else if (checkboxName === 'paramClipp') {
            this.paramClipp = checked;
        } else if (checkboxName === 'paramSolo') {
            this.paramSolo = checked;
        }
        this.loadDeadlines();
    }
}