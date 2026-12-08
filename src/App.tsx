import { useCallback, useEffect, useRef, useState } from 'react';
import { createCubeMesh, extrudeFace, insetFace, bevelFace, triangulateMesh, validateMesh, type EditableMesh } from './engine/mesh-core';
import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { TransformControls } from 'three/examples/jsm/controls/TransformControls.js';
import { Circle, Cone, Cuboid, Eye, EyeOff, Grid3X3, Layers3, Maximize2, Move3D, Plus, Rotate3D, Search, Settings2, TSlidersHorizontal, Sparkles, Square, Undo2, Redo2, MousePointer2, Hand, Magnet, ChevronDown, PanelLeftClose, PanelRightClose, Camera, Save, Menu, Download } from 'lucide-react';
