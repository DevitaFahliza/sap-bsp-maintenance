const CATALOG = {
  t5:{ type:"5", name:"Bagian Objek", en:"Object Part", color:"var(--t5)", groups:[
    {code:"CNC-SPDL", label:"Spindle", codes:[
      ["SPDL-01","Spindle motor"],["SPDL-02","Spindle bearing"],["SPDL-03","Collet / tool holder (HSK/ISO)"],
      ["SPDL-04","Drawbar / clamping unit"],["SPDL-05","Spindle cooling / fan"],["SPDL-06","Spindle encoder"]]},
    {code:"CNC-ATC", label:"Automatic Tool Changer", codes:[
      ["ATC-01","Tool magazine / carousel"],["ATC-02","Gripper arm"],["ATC-03","Tool clamp cylinder"],
      ["ATC-04","Tool sensor / proximity switch"],["ATC-05","Magazine drive motor"]]},
    {code:"CNC-AXIS", label:"Axis / Motion (X-Y-Z)", codes:[
      ["AXIS-01","Servo motor X/Y/Z"],["AXIS-02","Ball screw"],["AXIS-03","Linear guide / rail"],
      ["AXIS-04","Rack & pinion"],["AXIS-05","Coupling"],["AXIS-06","Encoder / linear scale"],["AXIS-07","Limit / home switch"]]},
    {code:"CNC-VAC", label:"Vacuum System", codes:[
      ["VAC-01","Vacuum pump"],["VAC-02","Vacuum valve / manifold"],["VAC-03","Vacuum table / pods"],
      ["VAC-04","Seal / gasket"],["VAC-05","Vacuum sensor / gauge"]]},
    {code:"CNC-PNEU", label:"Pneumatic", codes:[
      ["PNEU-01","Air supply line"],["PNEU-02","FRL unit (filter/regulator/lubricator)"],["PNEU-03","Solenoid valve"],
      ["PNEU-04","Pneumatic cylinder"],["PNEU-05","Air hose / fitting"],["PNEU-06","Pressure switch"]]},
    {code:"CNC-ELEC", label:"Electrical / Power", codes:[
      ["ELEC-01","Main supply / MCB"],["ELEC-02","Servo drive / amplifier"],["ELEC-03","VFD / inverter"],
      ["ELEC-04","Contactor / relay"],["ELEC-05","Wiring / terminal"],["ELEC-06","PSU 24V / transformer"],["ELEC-07","Panel cooling fan"]]},
    {code:"CNC-CTRL", label:"Controller / Software", codes:[
      ["CTRL-01","CNC controller (NC unit)"],["CTRL-02","HMI / operator panel"],["CTRL-03","PLC"],
      ["CTRL-04","I/O module"],["CTRL-05","Network / fieldbus"],["CTRL-06","NC program / parameter"]]},
    {code:"CNC-LUBE", label:"Lubrication", codes:[
      ["LUBE-01","Central lubrication pump"],["LUBE-02","Metering / distributor"],["LUBE-03","Lube line / nozzle"],["LUBE-04","Level sensor"]]},
    {code:"CNC-DUST", label:"Dust Extraction", codes:[
      ["DUST-01","Extraction fan / blower"],["DUST-02","Hood / duct"],["DUST-03","Filter / bag"],["DUST-04","Damper / gate"]]},
    {code:"CNC-SAFE", label:"Safety", codes:[
      ["SAFE-01","E-stop circuit"],["SAFE-02","Door / interlock"],["SAFE-03","Light curtain"],["SAFE-04","Safety relay"]]},
  ]},

  tD:{ type:"D", name:"Kerusakan / Problem", en:"Damage", color:"var(--tD)", groups:[
    {code:"DMG-MECH", label:"Mechanical", codes:[
      ["MECH-01","Abnormal noise / vibration"],["MECH-02","Wear / worn component"],["MECH-03","Breakage / crack"],
      ["MECH-04","Loose / misalignment"],["MECH-05","Jam / stuck"],["MECH-06","Excessive backlash / play"]]},
    {code:"DMG-ELEC", label:"Electrical", codes:[
      ["DELE-01","No power / dead"],["DELE-02","Short circuit / trip"],["DELE-03","Overheat"],
      ["DELE-04","Signal loss / intermittent"],["DELE-05","Fuse / MCB blown"]]},
    {code:"DMG-CTRL", label:"Control / Software", codes:[
      ["DCTL-01","Alarm / fault code"],["DCTL-02","Servo error / overload"],["DCTL-03","Communication error"],
      ["DCTL-04","Following / position error"],["DCTL-05","HMI freeze / no display"],["DCTL-06","Program error"]]},
    {code:"DMG-PNV", label:"Pneumatic / Vacuum", codes:[
      ["DPNV-01","Air / vacuum leak"],["DPNV-02","Low pressure / vacuum"],["DPNV-03","Valve not actuating"],["DPNV-04","Cylinder not moving"]]},
    {code:"DMG-PROC", label:"Process / Quality", codes:[
      ["DPRC-01","Poor cut quality / burn mark"],["DPRC-02","Dimension out of tolerance"],
      ["DPRC-03","Tool breakage"],["DPRC-04","Workpiece slip (vacuum loss)"]]},
    {code:"DMG-FLD", label:"Fluid / Lube", codes:[
      ["DFLD-01","Lube starvation / low level"],["DFLD-02","Oil leak"],["DFLD-03","Cooling failure / overheat"]]},
  ]},

  t2:{ type:"2", name:"Penyebab", en:"Cause", color:"var(--t2)", groups:[
    {code:"CAU-WEAR", label:"Wear & Tear", codes:[
      ["WEAR-01","Normal wear / end of life"],["WEAR-02","Bearing worn"],["WEAR-03","Seal deterioration"],["WEAR-04","Consumable / tool worn"]]},
    {code:"CAU-MAINT", label:"Maintenance Related", codes:[
      ["MNT-01","Missed / overdue PM"],["MNT-02","Improper lubrication"],["MNT-03","Improper install / repair"],["MNT-04","Not retorqued / loose"]]},
    {code:"CAU-OPER", label:"Operation Related", codes:[
      ["OPR-01","Operator error / misuse"],["OPR-02","Overload / wrong feed-speed"],["OPR-03","Crash / collision"],["OPR-04","Wrong setup / fixture"]]},
    {code:"CAU-ENV", label:"Environmental", codes:[
      ["ENV-01","Dust contamination"],["ENV-02","Humidity / temperature"],["ENV-03","Power surge / fluctuation"],["ENV-04","Air contamination (water/oil)"]]},
    {code:"CAU-MATL", label:"Material / Spare Part", codes:[
      ["MTL-01","Defective spare part"],["MTL-02","Wrong spare part"],["MTL-03","Workpiece material defect"]]},
    {code:"CAU-UNK", label:"Undetermined", codes:[
      ["UNK-01","Unknown / under investigation"],["UNK-02","No fault found"]]},
  ]},

  tA:{ type:"A", name:"Aktivitas", en:"Activity", color:"var(--tA)", groups:[
    {code:"ACT-REP", label:"Repair Action", codes:[
      ["ACT-01","Replace component"],["ACT-02","Repair / rework"],["ACT-03","Adjust / align"],["ACT-04","Clean"],
      ["ACT-05","Lubricate"],["ACT-06","Tighten / retorque"],["ACT-07","Reset / reboot"],
      ["ACT-08","Reprogram / set parameter"],["ACT-09","Inspect only"]]},
  ]},
};