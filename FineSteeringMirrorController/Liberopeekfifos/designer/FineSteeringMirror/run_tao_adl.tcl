set_device -family {SmartFusion2} -die {M2S010} -speed {STD}
read_adl {/home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/designer/FineSteeringMirror/FineSteeringMirror.adl}
read_afl {/home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/designer/FineSteeringMirror/FineSteeringMirror.afl}
map_netlist
read_sdc {/home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/constraint/FineSteeringMirror_derived_constraints.sdc}
read_sdc {/home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/constraint/user.sdc}
read_sdc {/home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/constraint/user_pnr.sdc}
check_constraints {/home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/constraint/placer_sdc_errors.log}
write_sdc -mode layout {/home/summer/projects/CGraph/firmware/FineSteeringMirrorController/Liberopeekfifos/designer/FineSteeringMirror/place_route.sdc}
